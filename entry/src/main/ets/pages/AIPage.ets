import { router } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BillManager } from '../manager/BillManager';
import { BudgetManager } from '../manager/BudgetManager';
import { chatWithAI } from '../service/AIService';

const PREF_NAME = 'FinanceMindSettings';
const AI_CHAT_KEY = 'ai_chat_messages';

interface ChatMessage {
  role: 'user' | 'ai';
  content: string;
  time: string;
}

@Entry
@Component
struct AIPage {
  @State messages: ChatMessage[] = [];
  @State inputText: string = '';
  @State isLoading: boolean = false;
  @State yearMonth: string = '';
  @State systemPrompt: string = '';
  private billManager: BillManager = new BillManager(getContext(this));
  private budgetManager: BudgetManager = new BudgetManager(getContext(this));
  private scroller: Scroller = new Scroller();

  async aboutToAppear(): Promise<void> {
    const now = new Date();
    this.yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    await this.buildSystemPrompt();
    const loaded = await this.loadMessages();
    if (!loaded) {
      await this.initChat();
    }
  }

  async loadMessages(): Promise<boolean> {
    try {
      const pref = await preferences.getPreferences(getContext(this) as common.UIAbilityContext, PREF_NAME);
      const saved = pref.getSync(AI_CHAT_KEY, '') as string;
      if (saved) {
        const parsed = JSON.parse(saved) as ChatMessage[];
        if (parsed.length > 0) {
          this.messages = parsed;
          return true;
        }
      }
    } catch (_e) {
      // Load failed, will re-init
    }
    return false;
  }

  async saveMessages(): Promise<void> {
    try {
      const pref = await preferences.getPreferences(getContext(this) as common.UIAbilityContext, PREF_NAME);
      await pref.put(AI_CHAT_KEY, JSON.stringify(this.messages));
      await pref.flush();
    } catch (_e) {
      // Silently fail
    }
  }

  async buildSystemPrompt(): Promise<void> {
    const summary = await this.billManager.getMonthSummary(this.yearMonth);
    const monthExpense = summary.expense;
    const budgetTotal = await this.budgetManager.getTotalBudget(this.yearMonth);

    const catMap = await this.billManager.getCategoryExpenseSummary(this.yearMonth);
    const catObj: Record<string, number> = {};
    catMap.forEach((v: number, k: string) => { catObj[k] = v; });

    const months: string[] = [];
    const now = new Date();
    for (let i = 2; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
      months.push(`${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`);
    }
    const trends = await this.billManager.getMonthTrends(months);
    const trendStr = trends.map((t) => `${t.month}: 收入${t.income.toFixed(0)} 支出${t.expense.toFixed(0)}`).join(', ');

    this.systemPrompt = `你是一个专业的个人财务助手，名为 FinanceMind。
用户当前月份：${this.yearMonth}
用户财务数据：
- 本月总预算：${budgetTotal > 0 ? budgetTotal.toFixed(0) + '元' : '未设置'}
- 本月已支出：${monthExpense.toFixed(0)}元
- 本月已收入：${summary.income.toFixed(0)}元
- 各分类支出：${JSON.stringify(catObj)}
- 近3个月趋势：${trendStr}

请基于以上数据回答用户问题。回答要求：
1. 给出具体数字和建议
2. 回答简洁，控制在150字以内
3. 语气友好，像朋友聊天
4. 如果用户问"我还能花多少"，要给出剩余预算和日均建议
5. 如果发现异常消费（如某分类占比过高），主动提醒`;
  }

  async initChat(): Promise<void> {
    const summary = await this.billManager.getMonthSummary(this.yearMonth);
    const monthExpense = summary.expense;
    const budgetTotal = await this.budgetManager.getTotalBudget(this.yearMonth);

    const greeting = this.buildGreeting(summary.income, monthExpense, budgetTotal);
    this.messages = [{ role: 'ai', content: greeting, time: this.nowTime() }];
    this.saveMessages();
  }

  buildGreeting(income: number, expense: number, budget: number): string {
    if (expense === 0) {
      return '你好！我是你的AI财务助手 🤖\n\n本月暂无支出记录。开始记账后，我会帮你分析消费结构、预警超支、提供省钱建议。\n\n你可以问我：\n• "我还能花多少？"\n• "这个月什么花得最多？"\n• "帮我分析消费习惯"';
    }
    const remaining = budget > 0 ? (budget - expense).toFixed(0) : '（未设预算）';
    return `你好！我是你的AI财务助手 🤖\n\n📊 本月概览：\n• 收入：¥${income.toFixed(0)}\n• 支出：¥${expense.toFixed(0)}\n• 预算剩余：¥${remaining}\n\n你可以直接问我任何财务问题，比如"我还能花多少"、"帮我分析支出"或者"给点省钱建议"~`;
  }

  async sendMessage(): Promise<void> {
    const text = this.inputText.trim();
    if (!text || this.isLoading) {
      return;
    }

    this.messages.push({ role: 'user', content: text, time: this.nowTime() });
    this.inputText = '';
    this.isLoading = true;

    const reply = await chatWithAI(getContext(this), text, this.systemPrompt);
    this.messages.push({ role: 'ai', content: reply, time: this.nowTime() });
    this.isLoading = false;
    this.saveMessages();
    this.scroller.scrollEdge(Edge.Bottom);
  }

  nowTime(): string {
    const d = new Date();
    return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
  }

  build() {
    Column() {
      // Header
      Row() {
        Button('返回')
          .fontSize(13)
          .height(32)
          .borderRadius(16)
          .backgroundColor('#F0F0F0')
          .fontColor('#333')
          .padding({ left: 12, right: 12 })
          .onClick(() => { router.back(); })
        Text('AI 财务助手')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
        Row().width(63)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

      // Chat messages
      Scroll(this.scroller) {
        Column() {
          ForEach(this.messages, (msg: ChatMessage) => {
            if (msg.role === 'ai') {
              Row() {
                Text('🤖')
                  .fontSize(24)
                  .margin({ right: 8 })
                Column() {
                  Text(msg.content)
                    .fontSize(14)
                    .fontColor('#333')
                    .padding(12)
                    .borderRadius(12)
                    .backgroundColor('#FFF')
                    .constraintSize({ maxWidth: '80%' })
                  Text(msg.time)
                    .fontSize(10)
                    .fontColor('#CCC')
                    .margin({ top: 4, left: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                Blank()
              }
              .width('100%')
              .padding({ top: 8, bottom: 8 })
            } else {
              Row() {
                Blank()
                Column() {
                  Text(msg.content)
                    .fontSize(14)
                    .fontColor('#FFF')
                    .padding(12)
                    .borderRadius(12)
                    .backgroundColor('#FF6B6B')
                    .constraintSize({ maxWidth: '80%' })
                  Text(msg.time)
                    .fontSize(10)
                    .fontColor('#CCC')
                    .margin({ top: 4, right: 4 })
                }
                .alignItems(HorizontalAlign.End)
              }
              .width('100%')
              .padding({ top: 8, bottom: 8 })
            }
          })

          if (this.isLoading) {
            Row() {
              Text('🤖')
                .fontSize(24)
                .margin({ right: 8 })
              Text('思考中...')
                .fontSize(13)
                .fontColor('#999')
                .padding(12)
                .borderRadius(12)
                .backgroundColor('#F0F0F0')
              Blank()
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .onAreaChange(() => {
        this.scroller.scrollEdge(Edge.Bottom);
      })

      // Quick questions
      Row() {
        Button('我还能花多少')
          .fontSize(11).height(28).borderRadius(14)
          .backgroundColor('#F0F0F0').fontColor('#666')
          .padding({ left: 10, right: 10 })
          .onClick(() => { this.inputText = '我还能花多少'; this.sendMessage(); })
        Button('省钱建议')
          .fontSize(11).height(28).borderRadius(14)
          .backgroundColor('#F0F0F0').fontColor('#666')
          .padding({ left: 10, right: 10 })
          .margin({ left: 6 })
          .onClick(() => { this.inputText = '给我一些省钱建议'; this.sendMessage(); })
        Button('分析支出')
          .fontSize(11).height(28).borderRadius(14)
          .backgroundColor('#F0F0F0').fontColor('#666')
          .padding({ left: 10, right: 10 })
          .margin({ left: 6 })
          .onClick(() => { this.inputText = '帮我分析本月的消费结构'; this.sendMessage(); })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 4 })

      // Input area
      Row() {
        TextInput({ placeholder: '输入问题...', text: this.inputText })
          .fontSize(14)
          .height(40)
          .backgroundColor('#F5F5F5')
          .borderRadius(20)
          .layoutWeight(1)
          .onChange((value: string) => { this.inputText = value; })
          .onSubmit(() => { this.sendMessage(); })

        Button('发送')
          .fontSize(14)
          .height(40)
          .padding({ left: 16, right: 16 })
          .borderRadius(20)
          .backgroundColor('#FF6B6B')
          .fontColor('#FFF')
          .margin({ left: 8 })
          .onClick(() => { this.sendMessage(); })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 12 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6FA')
  }
}
