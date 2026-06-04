import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { userAuth } from '@kit.UserAuthenticationKit';
import { util } from '@kit.ArkTS';

const PREF_NAME = 'FinanceMindSettings';
const KEY_ALIAS = 'FinanceMindAESKey';

// AES-256-GCM encryption helper
export class SecurityManager {
  private context: common.Context;

  constructor(context: common.Context) {
    this.context = context;
  }

  // Generate and persist an AES-256 key
  private async getOrCreateKey(): Promise<cryptoFramework.SymKey> {
    try {
      // Check if key material exists in preferences
      const pref = await preferences.getPreferences(this.context, PREF_NAME);
      const keyB64 = pref.getSync('aes_key_base64', '') as string;

      if (keyB64 && keyB64.length > 0) {
        // Restore key from stored material
        const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
        const keyBlob: cryptoFramework.DataBlob = {
          data: this.base64ToUint8Array(keyB64)
        };
        return keyGenerator.convertKey(keyBlob);
      } else {
        // Generate new key
        const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
        const symKey = await keyGenerator.generateSymKey();
        // Get key material and store it
        const keyMaterial = symKey.getEncoded();
        const keyBase64 = this.uint8ArrayToBase64(new Uint8Array(keyMaterial.data));
        await pref.put('aes_key_base64', keyBase64);
        await pref.flush();
        return symKey;
      }
    } catch (_e) {
      // Fallback: generate a new key
      const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
      return keyGenerator.generateSymKey();
    }
  }

  // Encrypt text using AES-256-GCM
  async encrypt(plainText: string): Promise<string> {
    try {
      const symKey = await this.getOrCreateKey();
      const cipher = cryptoFramework.createCipher('AES256|GCM|PKCS7');
      const iv: cryptoFramework.DataBlob = {
        data: this.generateRandomIV(12)
      };
      const params: cryptoFramework.GcmParamsSpec = {
        iv: iv,
        aad: { data: new Uint8Array(0) },
        authTag: { data: new Uint8Array(16) },
        algName: 'GcmParamsSpec'
      };
      await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, symKey, params);
      const plainData: cryptoFramework.DataBlob = {
        data: this.stringToUint8Array(plainText)
      };
      const encrypted = await cipher.doFinal(plainData);
      // Format: base64(iv) + ':' + base64(ciphertext) + ':' + base64(authTag)
      const result = this.uint8ArrayToBase64(new Uint8Array(iv.data)) + ':' +
        this.uint8ArrayToBase64(new Uint8Array(encrypted.data)) + ':' +
        this.uint8ArrayToBase64(new Uint8Array(params.authTag.data));
      return result;
    } catch (_e) {
      return plainText; // Plaintext fallback on encryption failure
    }
  }

  // Decrypt text
  async decrypt(cipherText: string): Promise<string> {
    try {
      const parts = cipherText.split(':');
      if (parts.length !== 3) {
        return cipherText; // Not encrypted, return as-is
      }

      const symKey = await this.getOrCreateKey();
      const decipher = cryptoFramework.createCipher('AES256|GCM|PKCS7');
      const iv: cryptoFramework.DataBlob = {
        data: this.base64ToUint8Array(parts[0])
      };
      const authTag: cryptoFramework.DataBlob = {
        data: this.base64ToUint8Array(parts[2])
      };
      const params: cryptoFramework.GcmParamsSpec = {
        iv: iv,
        aad: { data: new Uint8Array(0) },
        authTag: authTag,
        algName: 'GcmParamsSpec'
      };
      await decipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, symKey, params);
      const cipherData: cryptoFramework.DataBlob = {
        data: this.base64ToUint8Array(parts[1])
      };
      const decrypted = await decipher.doFinal(cipherData);
      return this.uint8ArrayToString(new Uint8Array(decrypted.data));
    } catch (_e) {
      return cipherText; // Return as-is on decryption failure
    }
  }

  // Biometric authentication
  async authenticateWithBiometrics(): Promise<boolean> {
    try {
      const authParam: userAuth.AuthParam = {
        challenge: new Uint8Array(16),
        authType: [userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
        authTrustLevel: userAuth.AuthTrustLevel.ATL3
      };
      const widgetParam: userAuth.WidgetParam = {
        title: '身份验证',
        navigationButtonText: '取消'
      };
      const userAuthInstance: userAuth.UserAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
      return new Promise<boolean>((resolve) => {
        const authCallback: userAuth.IAuthCallback = {
          onResult: (result: userAuth.UserAuthResult) => {
            resolve(Number(result) === Number(userAuth.UserAuthResultCode.SUCCESS));
          }
        };
        userAuthInstance.on('result', authCallback);
        userAuthInstance.start();
      });
    } catch (_e) {
      return false;
    }
  }

  // Check if biometric is available
  isBiometricAvailable(): boolean {
    try {
      userAuth.getAvailableStatus(userAuth.UserAuthType.FACE, userAuth.AuthTrustLevel.ATL3);
      return true;
    } catch (_e) {
      return false;
    }
  }

  // Generate random IV for GCM
  private generateRandomIV(length: number): Uint8Array {
    const iv = new Uint8Array(length);
    for (let i = 0; i < length; i++) {
      iv[i] = Math.floor(Math.random() * 256);
    }
    return iv;
  }

  // Utility: string to Uint8Array
  private stringToUint8Array(str: string): Uint8Array {
    const encoder = new util.TextEncoder();
    return encoder.encodeInto(str);
  }

  // Utility: Uint8Array to string
  private uint8ArrayToString(data: Uint8Array): string {
    const decoder = new util.TextDecoder();
    return decoder.decodeWithStream(data, { stream: false });
  }

  // Utility: Uint8Array to base64
  private uint8ArrayToBase64(data: Uint8Array): string {
    const base64Helper = new util.Base64Helper();
    return base64Helper.encodeToStringSync(data);
  }

  // Utility: base64 to Uint8Array
  private base64ToUint8Array(base64: string): Uint8Array {
    const base64Helper = new util.Base64Helper();
    return base64Helper.decodeSync(base64);
  }
}
