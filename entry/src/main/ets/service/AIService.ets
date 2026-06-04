import { http } from '@kit.NetworkKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const DEEPSEEK_URL = 'https://api.deepseek.com/chat/completions';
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

export interface ParsedBillResult {
  amount: number;
  category: string;
  date: string;
  remark: string;
  billType: number; // 0=expense, 1=income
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

export async function saveApiKey(context: common.Context, key: string): Promise<void> {
  const pref = await preferences.getPreferences(context, PREF_NAME);
  await pref.put('deepseek_api_key', key);
  await pref.flush();
}

export async function getStoredApiKey(context: common.Context): Promise<string> {
  return getApiKey(context);
}

export async function chatWithAI(
  context: common.Context,
  userMessage: string,
  systemPrompt: string
): Promise<string> {
  const apiKey = await getApiKey(context);
  if (!apiKey) {
    return '请先在"我的"页面设置 DeepSeek API Key 以启用 AI 对话功能。\n\n获取方式：访问 https://platform.deepseek.com 注册并获取 API Key。';
  }

  const msg1: ChatMessageItem = { role: 'system', content: systemPrompt };
  const msg2: ChatMessageItem = { role: 'user', content: userMessage };
  const messages: ChatMessageItem[] = [msg1, msg2];

  const requestBody = JSON.stringify({
    model: 'deepseek-chat',
    messages: messages,
    max_tokens: 600,
    temperature: 0.7
  });

  return new Promise<string>((resolve) => {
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
        connectTimeout: 15000,
        readTimeout: 30000
      },
      (err, data) => {
        httpRequest.destroy();
        if (err) {
          resolve('抱歉，AI 服务请求失败：' + (err.message ?? '网络错误') +
            '\n\n请检查：\n1. API Key 是否正确\n2. 网络连接是否正常\n3. DeepSeek 账户余额是否充足');
          return;
        }
        try {
          const resultStr: string = data.result as string;
          const result: DeepSeekResponse = JSON.parse(resultStr) as DeepSeekResponse;
          if (result.choices && result.choices.length > 0) {
            resolve(result.choices[0].message.content);
          } else {
            resolve('AI 返回了空结果，请稍后重试。');
          }
        } catch (_e) {
          resolve('解析 AI 回复时出错，请稍后重试。');
        }
      }
    );
  });
}

// Natural language accounting parser
export async function parseAccountingText(
  context: common.Context,
  inputText: string
): Promise<ParsedBillResult | null> {
  const apiKey = await getApiKey(context);
  if (!apiKey) {
    return null;
  }

  const today = new Date();
  const todayStr = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-${String(today.getDate()).padStart(2, '0')}`;

  const systemPrompt = `你是一个记账文本解析器。用户会用自然语言描述一笔交易，你需要提取关键信息并以JSON格式返回。

规则：
1. 判断是支出还是收入（收入关键词：工资、收到、报销、红包、退款、兼职、理财收益；支出为默认）
2. 提取金额（数字，单位可能是元、块、刀、美元等）
3. 推断分类。支出分类：餐饮(含早餐/午餐/晚餐/外卖/咖啡饮品)、交通(含地铁公交/打车网约车/停车/加油/高铁机票)、购物(含日常用品/服装/数码电子/美妆个护)、居家(含房租房贷/水电费/物业/家具装修)、娱乐(含电影演出/游戏/旅游/运动健身)、医疗(含就诊药品/体检/保险)、教育(含课程培训/书籍文具)、其他
   收入分类：工资、兼职、理财、红包、报销、其他收入
4. 推断日期。如果提到"今天"则为${todayStr}，"昨天"则往前一天，"前天"则往前两天，"明天"则往后一天。如果提到具体日期如"6月3号"则解析为当年该日期。默认使用"今天"
5. 提取备注（商品或服务名称，如"火锅"、"地铁卡"）
6. 金额必须为数字类型，不要带单位

返回格式（仅返回JSON，不要其他文字）：
{"amount": 数字, "category": "分类名", "date": "YYYY-MM-DD", "remark": "备注", "billType": 0或1}

注意：billType=0表示支出，billType=1表示收入。`;

  const messages: ChatMessageItem[] = [
    { role: 'system', content: systemPrompt },
    { role: 'user', content: inputText }
  ];

  const requestBody = JSON.stringify({
    model: 'deepseek-chat',
    messages: messages,
    max_tokens: 200,
    temperature: 0.1
  });

  return new Promise<ParsedBillResult | null>((resolve) => {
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
        connectTimeout: 10000,
        readTimeout: 15000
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
            // Extract JSON from response (may have markdown code fences)
            const jsonMatch = content.match(/\{[\s\S]*\}/);
            if (jsonMatch) {
              const parsed = JSON.parse(jsonMatch[0]) as ParsedBillResult;
              // Validate and fix
              if (typeof parsed.amount === 'number' && parsed.amount > 0) {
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

export interface OCRParseResult {
  merchant: string;
  amount: number;
  date: string;
  items: string;
  category: string;
}

// Parse raw OCR text from receipt images into structured transaction data
export async function parseOCRText(
  context: common.Context,
  ocrText: string
): Promise<OCRParseResult | null> {
  const apiKey = await getApiKey(context);
  if (!apiKey || !ocrText || ocrText.trim().length === 0) {
    return null;
  }

  const today = new Date();
  const todayStr = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-${String(today.getDate()).padStart(2, '0')}`;

  const systemPrompt = `你是一个票据信息提取器。从OCR识别的票据文本中提取结构化信息。

票据可能是：超市小票、餐厅收据、电子发票、打车票等。

提取字段：
1. merchant: 商户名称（如"海底捞火锅"、"沃尔玛"）
2. amount: 总金额（数字，单位元）
3. date: 日期（YYYY-MM-DD格式，无法识别则用${todayStr}）
4. items: 商品或服务摘要（简短概括，不超过20字）
5. category: 推荐分类名

返回格式（仅返回JSON，不要其他文字）：
{"merchant": "商户名", "amount": 数字, "date": "日期", "items": "摘要", "category": "推荐分类名"}`;

  const messages: ChatMessageItem[] = [
    { role: 'system', content: systemPrompt },
    { role: 'user', content: ocrText }
  ];

  const requestBody = JSON.stringify({
    model: 'deepseek-chat',
    messages: messages,
    max_tokens: 300,
    temperature: 0.1
  });

  return new Promise<OCRParseResult | null>((resolve) => {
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
        connectTimeout: 10000,
        readTimeout: 15000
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
              const parsed = JSON.parse(jsonMatch[0]) as OCRParseResult;
              if (parsed.amount && parsed.amount > 0) {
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
