import { http } from '@kit.NetworkKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const DEEPSEEK_URL = 'https://api.deepseek.com/chat/completions';
const GLM_URL = 'https://open.bigmodel.cn/api/paas/v4/chat/completions';
const PREF_NAME = 'FinanceMindSettings';

interface ChatMessageItem {
  role: string;
  content: string;
}

interface DeepSeekResponse {
  choices: DeepSeekChoice[];
}

interface DeepSeekChoice {
  message: DeepSeekMessage;
}

interface DeepSeekMessage {
  content: string;
}

export interface CategorySuggestion {
  category: string;
  confidence: number;
}

async function getApiKey(context: common.Context): Promise<string> {
  try {
    const pref = await preferences.getPreferences(context, PREF_NAME);
    const key = pref.getSync('deepseek_api_key', '') as string;
    return key;
  } catch (_e) {
    return '';
  }
}

async function getQwenApiKey(context: common.Context): Promise<string> {
  try {
    const pref = await preferences.getPreferences(context, PREF_NAME);
    const key = pref.getSync('qwen_api_key', '') as string;
    return key;
  } catch (_e) {
    return '';
  }
}

async function getGlmApiKey(context: common.Context): Promise<string> {
  try {
    const pref = await preferences.getPreferences(context, PREF_NAME);
    const key = pref.getSync('glm_api_key', '') as string;
    return key;
  } catch (_e) {
    return '';
  }
}

export async function saveApiKey(context: common.Context, key: string): Promise<void> {
  const pref = await preferences.getPreferences(context, PREF_NAME);
  await pref.put('glm_api_key', key);
  await pref.flush();
}

export async function getStoredApiKey(context: common.Context): Promise<string> {
  return getGlmApiKey(context);
}

// Deprecated: kept for backward compat with suggestCategory (still uses DeepSeek)
export async function saveDeepSeekApiKey(context: common.Context, key: string): Promise<void> {
  const pref = await preferences.getPreferences(context, PREF_NAME);
  await pref.put('deepseek_api_key', key);
  await pref.flush();
}

export async function getStoredDeepSeekApiKey(context: common.Context): Promise<string> {
  return getApiKey(context);
}

export async function chatWithAI(
  context: common.Context,
  userMessage: string,
  systemPrompt: string
): Promise<string> {
  return chatWithGlm(context, userMessage, systemPrompt);
}

// 智谱 GLM-4-Flash (免费，国内直连)
export async function chatWithGlm(
  context: common.Context,
  userMessage: string,
  systemPrompt: string
): Promise<string> {
  const apiKey = await getGlmApiKey(context);
  if (!apiKey) {
    return '请先在"我的"页面设置智谱 API Key 以启用 AI 对话功能。\n\n获取方式：访问 https://open.bigmodel.cn/ 注册并获取 API Key（GLM-4-Flash 免费）。';
  }

  const msg1: ChatMessageItem = { role: 'system', content: systemPrompt };
  const msg2: ChatMessageItem = { role: 'user', content: userMessage };
  const messages: ChatMessageItem[] = [msg1, msg2];

  const requestBody = JSON.stringify({
    model: 'glm-4-flash',
    messages: messages,
    max_tokens: 600,
    temperature: 0.7
  });

  return new Promise<string>((resolve) => {
    const httpRequest = http.createHttp();
    httpRequest.request(
      GLM_URL,
      {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ' + apiKey
        },
        extraData: requestBody,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 30000
      },
      (err, data) => {
        httpRequest.destroy();
        if (err) {
          let detail = err.message ?? '网络错误';
          // Try to extract HTTP status from error
          resolve('抱歉，AI 服务请求失败：' + detail +
            '\n\n请检查：\n1. API Key 是否正确\n2. 网络连接是否正常');
          return;
        }
        try {
          const resultStr: string = data.result as string;
          // Debug: include raw response in error to diagnose
          const responseCode = data.responseCode;
          const result: DeepSeekResponse = JSON.parse(resultStr) as DeepSeekResponse;
          if (result.choices && result.choices.length > 0) {
            resolve(result.choices[0].message.content);
          } else {
            resolve('AI 返回了空结果（HTTP ' + (responseCode ?? '?') + '）：' + resultStr.slice(0, 200));
          }
        } catch (_e) {
          const debugStr: string = data.result as string;
          resolve('解析 AI 回复时出错（HTTP ' + (data.responseCode ?? '?') + '）：' + (debugStr ? debugStr.slice(0, 300) : '空响应'));
        }
      }
    );
  });
}

// AI category suggestion based on remark text
export async function suggestCategory(
  context: common.Context,
  remark: string,
  billType: number
): Promise<CategorySuggestion | null> {
  const apiKey = await getApiKey(context);
  if (!apiKey || !remark || remark.trim().length === 0) {
    return null;
  }

  const systemPrompt = `你是一个记账分类推荐器。根据用户输入的备注/描述文本，推荐最合适的分类。

支出分类及子分类：
- 餐饮：早餐、午餐、晚餐、外卖、咖啡/饮品
- 交通：地铁/公交、打车/网约车、停车、加油、高铁/机票
- 购物：日常用品、服装、数码电子、美妆个护
- 居家：房租/房贷、水电费、物业、家具/装修
- 娱乐：电影/演出、游戏、旅游、运动健身
- 医疗：就诊/药品、体检、保险
- 教育：课程/培训、书籍文具
- 其他：其他支出

收入分类：工资、兼职、理财、红包、报销、其他收入

返回格式（仅返回JSON，不要其他文字）：
{"category": "分类名", "confidence": 0.0到1.0之间的数字}

优先推荐子分类（如"午餐"而非"餐饮"），置信度根据匹配程度判断。`;

  const messages: ChatMessageItem[] = [
    { role: 'system', content: systemPrompt },
    { role: 'user', content: remark }
  ];

  const requestBody = JSON.stringify({
    model: 'deepseek-chat',
    messages: messages,
    max_tokens: 100,
    temperature: 0.1
  });

  return new Promise<CategorySuggestion | null>((resolve) => {
    const httpRequest = http.createHttp();
    httpRequest.request(
      DEEPSEEK_URL,
      {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ' + apiKey
        },
        extraData: requestBody,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 8000,
        readTimeout: 10000
      },
      (err, data) => {
        httpRequest.destroy();
        if (err) {
          resolve(null);
          return;
        }
        try {
          const resultStr: string = data.result as string;
          const result: DeepSeekResponse = JSON.parse(resultStr) as DeepSeekResponse;
          if (result.choices && result.choices.length > 0) {
            const content = result.choices[0].message.content.trim();
            const jsonMatch = content.match(/\{[\s\S]*\}/);
            if (jsonMatch) {
              const parsed = JSON.parse(jsonMatch[0]) as CategorySuggestion;
              if (parsed.category) {
                resolve(parsed);
              } else {
                resolve(null);
              }
            } else {
              resolve(null);
            }
          } else {
            resolve(null);
          }
        } catch (_e) {
          resolve(null);
        }
      }
    );
  });
}

