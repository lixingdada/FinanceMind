import { router } from '@kit.ArkUI';
import { parseOCRText, OCRParseResult } from '../service/AIService';
import { Bill, BillType } from '../model/Bill';
import { BillManager } from '../manager/BillManager';
import { camera, cameraPicker as picker } from '@kit.CameraKit';
import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct OCRPage {
  @State ocrText: string = '';
  @State isLoading: boolean = false;
  @State isCapturing: boolean = false;
  @State parseResult: OCRParseResult | null = null;
  @State resultMessage: string = '';
  @State captureMessage: string = '';
  private billManager: BillManager = new BillManager(getContext(this));

  // ==================== 拍照 + CoreVisionKit OCR ====================

  async onTakePhoto(): Promise<void> {
    this.isCapturing = true;
    this.captureMessage = '正在打开相机...';

    try {
      // Step 1: 调起系统相机拍照
      // picker = cameraPicker 别名, PickerMediaType.PHOTO = 'photo'
      const pickerProfile: picker.PickerProfile = {
        cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK,
      };

      const pickResult: picker.PickerResult = await picker.pick(
        getContext(),
        [picker.PickerMediaType.PHOTO],
        pickerProfile
      );

      if (pickResult.resultCode !== 0 || !pickResult.resultUri) {
        this.captureMessage = '未获取到照片，请重试';
        this.isCapturing = false;
        setTimeout(() => { this.captureMessage = ''; }, 2500);
        return;
      }

      const photoUri: string = pickResult.resultUri;
      this.captureMessage = '正在识别文字...';

      // Step 2: URI → PixelMap
      const imageSource: image.ImageSource = image.createImageSource(photoUri);
      const pixelMap: image.PixelMap = await imageSource.createPixelMap();

      // Step 3: 调用 CoreVisionKit 文字识别 (回调 → Promise 包装)
      const recognizedText: string = await this.recognizeText(pixelMap);

      // 释放资源
      pixelMap.release();

      if (!recognizedText || recognizedText.trim().length === 0) {
        this.captureMessage = '未能识别到文字，请手动输入';
        this.isCapturing = false;
        setTimeout(() => { this.captureMessage = ''; }, 3000);
        return;
      }

      // Step 4: 结果填入文本框，自动触发 AI 解析
      this.ocrText = recognizedText;
      this.captureMessage = '识别成功！正在 AI 解析...';
      this.isCapturing = false;
      setTimeout(() => { this.captureMessage = ''; }, 1500);

      this.onParse();
    } catch (err) {
      this.isCapturing = false;
      this.captureMessage = '拍照识别失败，可手动输入票据文字重试';
      setTimeout(() => { this.captureMessage = ''; }, 3500);
    }
  }

  /**
   * 将 CoreVisionKit 的回调式 recognizeText 包装为 Promise
   */
  private recognizeText(pixelMap: image.PixelMap): Promise<string> {
    return new Promise<string>((resolve, reject) => {
      const visionInfo: textRecognition.VisionInfo = {
        pixelMap: pixelMap
      };
      const config: textRecognition.TextRecognitionConfiguration = {
        isDirectionDetectionSupported: false
      };

      textRecognition.recognizeText(
        visionInfo,
        config,
        (error: BusinessError, data: textRecognition.TextRecognitionResult) => {
          if (error) {
            reject(error);
          } else {
            resolve(data.value);
          }
        }
      );
    });
  }

  // ==================== AI 解析票据文本 ====================

  async onParse(): Promise<void> {
    const text: string = this.ocrText.trim();
    if (!text || this.isLoading) {
      return;
    }

    this.isLoading = true;
    this.resultMessage = '';
    this.parseResult = null;

    const result: OCRParseResult | null = await parseOCRText(getContext(this), text);
    this.isLoading = false;

    if (result && result.amount > 0) {
      this.parseResult = result;
      this.resultMessage = '解析成功，请确认信息后保存';
    } else {
      this.resultMessage = '解析失败，请检查文本内容后重试';
      setTimeout(() => { this.resultMessage = ''; }, 2500);
    }
  }

  // ==================== 保存记账 ====================

  async onSave(): Promise<void> {
    if (!this.parseResult) {
      return;
    }

    const result: OCRParseResult = this.parseResult;
    const category: string = result.category || '其他支出';
    const remark: string = (result.merchant || '') + (result.items ? ' - ' + result.items : '');

    const bill: Bill = {
      id: 0,
      type: BillType.EXPENSE,
      amount: result.amount,
      category: category,
      remark: remark,
      date: result.date || this.todayStr(),
      createTime: Date.now()
    };

    try {
      await this.billManager.addBill(bill);
      AppStorage.set<number>('billRefreshKey', Date.now());
      router.back();
    } catch (_e) {
      this.resultMessage = '保存失败，请重试';
      setTimeout(() => { this.resultMessage = ''; }, 2500);
    }
  }

  todayStr(): string {
    const now: Date = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  }

  // ==================== UI ====================

  build() {
    Column() {
      Row() {
        Button('返回')
          .fontSize(14)
          .backgroundColor('#00000000')
          .fontColor('#333')
          .onClick(() => { router.back(); })
        Text('票据识别')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

      Scroll() {
        Column() {
          Column() {
            Text('📷 拍照识别票据')
              .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#333')
              .margin({ bottom: 6 })
            Text('拍摄收据/发票照片，系统将自动识别文字并由 AI 提取金额、商户、日期等信息')
              .fontSize(12).fontColor('#999').lineHeight(18)
          }
          .width('100%').padding(16).borderRadius(16).backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, top: 12, bottom: 12 })

          if (this.captureMessage) {
            Row() {
              if (this.isCapturing) {
                LoadingProgress().width(20).height(20).margin({ right: 8 })
              }
              Text(this.captureMessage)
                .fontSize(13)
                .fontColor(this.captureMessage.includes('成功') ? '#2ED573' :
                  this.captureMessage.includes('失败') ? '#FF6B6B' : '#FFA502')
            }
            .width('100%').padding({ left: 16, right: 16, top: 4, bottom: 4 })
          }

          Column() {
            Text('票据文本')
              .fontSize(14).fontWeight(FontWeight.Bold).fontColor('#333')
              .width('100%').margin({ bottom: 8 })

            TextArea({ placeholder: '拍照后自动填充识别结果，也可手动粘贴票据文字...', text: this.ocrText })
              .fontSize(14).height(140).backgroundColor('#F8F8F8')
              .borderRadius(10).padding(12).width('100%')
              .onChange((value: string) => { this.ocrText = value; })

            Row() {
              Button() {
                Row() {
                  Text('📷').fontSize(16).margin({ right: 4 })
                  Text(this.isCapturing ? '识别中...' : '拍照').fontSize(13)
                }
              }
              .height(36).borderRadius(18).backgroundColor('#F0F0F0').fontColor('#666')
              .padding({ left: 14, right: 14 })
              .enabled(!this.isCapturing && !this.isLoading)
              .opacity(this.isCapturing || this.isLoading ? 0.6 : 1)
              .onClick(() => { this.onTakePhoto(); })

              Blank()

              Button('识别解析')
                .fontSize(14).height(40).borderRadius(20)
                .backgroundColor(this.ocrText.trim() && !this.isLoading ? '#FF6B6B' : '#E0E0E0')
                .fontColor('#FFF').padding({ left: 20, right: 20 })
                .enabled(this.ocrText.trim().length > 0 && !this.isLoading)
                .onClick(() => { this.onParse(); })
            }
            .width('100%').margin({ top: 8 })
          }
          .width('100%').padding(16).borderRadius(16).backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          if (this.isLoading) {
            Column() {
              LoadingProgress().width(32).height(32).margin({ bottom: 8 })
              Text('AI 正在解析票据...').fontSize(13).fontColor('#999')
            }
            .width('100%').padding(20)
          }

          if (this.parseResult) {
            Column() {
              Text('识别结果')
                .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#333')
                .width('100%').margin({ bottom: 12 })

              Column() {
                this.ResultRow('商户', this.parseResult.merchant || '未识别')
                Divider().height(0.5).color('#F0F0F0')
                this.ResultRow('金额', '¥' + (this.parseResult.amount || 0).toFixed(2))
                Divider().height(0.5).color('#F0F0F0')
                this.ResultRow('日期', this.parseResult.date || this.todayStr())
                Divider().height(0.5).color('#F0F0F0')
                this.ResultRow('商品', this.parseResult.items || '未识别')
                Divider().height(0.5).color('#F0F0F0')
                this.ResultRow('分类', this.parseResult.category || '其他')
              }
              .width('100%').padding(12).borderRadius(12).backgroundColor('#F8F8F8')
              .margin({ bottom: 16 })

              Button('确认记账')
                .fontSize(16).width('100%').height(48).borderRadius(24)
                .backgroundColor('#FF6B6B').fontColor('#FFF')
                .shadow({ radius: 8, color: '#30FF6B6B', offsetY: 2 })
                .onClick(() => { this.onSave(); })
            }
            .width('100%').padding(16).borderRadius(16).backgroundColor('#FFF')
            .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
            .margin({ left: 16, right: 16, bottom: 12 })
          }

          if (this.resultMessage) {
            Text(this.resultMessage)
              .fontSize(13)
              .fontColor(this.resultMessage.includes('成功') ? '#2ED573' : '#FF6B6B')
              .width('100%').textAlign(TextAlign.Center).padding(8)
          }

          Blank().height(40)
        }
        .width('100%')
      }
      .width('100%').layoutWeight(1).scrollBar(BarState.Off)
    }
    .width('100%').height('100%').backgroundColor('#F5F6FA')
  }

  @Builder
  ResultRow(label: string, value: string) {
    Row() {
      Text(label).fontSize(13).fontColor('#999').width(60)
      Text(value).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#333').layoutWeight(1)
    }
    .width('100%').padding({ top: 10, bottom: 10 })
  }
}
