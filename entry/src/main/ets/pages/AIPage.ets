import { router } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BillManager } from '../manager/BillManager';
import { BudgetManager } from '../manager/BudgetManager';
import { chatWithAI } from '../service/AIService';
import {
  COLOR_PRIMARY, COLOR_BG, COLOR_AI_BG, COLOR_CARD_BG, COLOR_TEXT_DARK,
  COLOR_TEXT_MUTED, COLOR_DIVIDER, COLOR_FILTER_BG, COLOR_TOAST_BG,
  SPACING_PAGE_HORIZONTAL, RADIUS_SMALL_BTN, RADIUS_TAG, RADIUS_BUTTON,
  FONT_TITLE, FONT_BODY, FONT_SUBTITLE, FONT_LABEL
} from '../common/Theme';

const PREF_NAME = 'FinanceMindSettings';
const AI_CHAT_KEY = 'ai_chat_messages';

interface ChatMessage {
  role: 'user' | 'ai';
  content: string;
  time: string;
}

interface MarginTop {
  top: number;
}

interface BubbleRadius {
  topLeft: number;
  topRight: number;
  bottomLeft: number;
  bottomRight: number;
}

// 预定义气泡圆角
const AI_BUBBLE_RADIUS: BubbleRadius = { topLeft: 4, topRight: 16, bottomLeft: 16, bottomRight: 16 };
const USER_BUBBLE_RADIUS: BubbleRadius = { topLeft: 16, topRight: 16, bottomLeft: 16, bottomRight: 4 };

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
    // 多次尝试跳到底部（无动画），覆盖不同渲染时机
    setTimeout(() => {
      this.scroller.scrollTo({ xOffset: 0, yOffset: 99999, animation: { duration: 0 } });
    }, 100);
    setTimeout(() => {
      this.scroller.scrollTo({ xOffset: 0, yOffset: 99999, animation: { duration: 0 } });
    }, 300);
    setTimeout(() => {
      this.scroller.scrollTo({ xOffset: 0, yOffset: 99999, animation: { duration: 0 } });
    }, 600);
  }

  scrollToEnd(delay: number = 150): void {
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, delay);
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
    this.scrollToEnd(150);

    const reply = await chatWithAI(getContext(this), text, this.systemPrompt);
    this.messages.push({ role: 'ai', content: reply, time: this.nowTime() });
    this.isLoading = false;
    this.saveMessages();
    this.scrollToEnd(200);
  }

  nowTime(): string {
    const d = new Date();
    return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
  }

  // 判断是否需要显示时间戳（连续同角色消息只显示第一条的时间）
  shouldShowTime(index: number): boolean {
    if (index === 0) return true;
    const prev = this.messages[index - 1];
    const curr = this.messages[index];
    // 同角色间隔超过30秒或角色不同时显示时间
    if (prev.role !== curr.role) return true;
    return false;
  }

  // 判断气泡是否需要特殊圆角（同角色连续消息时的衔接）
  getBubbleMargin(index: number): MarginTop {
    if (index === 0) {
      return { top: 0 } as MarginTop;
    }
    const prev = this.messages[index - 1];
    const curr = this.messages[index];
    if (prev.role !== curr.role) {
      return { top: 16 } as MarginTop;
    }
    return { top: 4 } as MarginTop;
  }

  build() {
    Column() {
      // Header
      Row() {
        Button('返回')
          .fontSize(FONT_SUBTITLE)
          .height(32)
          .borderRadius(RADIUS_SMALL_BTN)
          .backgroundColor(COLOR_DIVIDER)
          .fontColor(COLOR_TEXT_DARK)
          .padding({ left: 12, right: 12 })
          .onClick(() => { router.back(); })
        Text('AI 财务助手')
          .fontSize(FONT_TITLE)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Row().width(63)
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: SPACING_PAGE_HORIZONTAL, bottom: 8 })
      .backgroundColor(COLOR_CARD_BG)

      // Chat messages
      Scroll(this.scroller) {
        Column() {
          ForEach(this.messages, (msg: ChatMessage, index: number) => {
            Column() {
              // 时间戳居中显示
              if (this.shouldShowTime(index)) {
                Text(msg.time)
                  .fontSize(FONT_LABEL)
                  .fontColor(COLOR_TEXT_MUTED)
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding({ top: 4, bottom: 4 })
              }

              if (msg.role === 'ai') {
                // AI消息 - 左对齐，左侧机器人头像
                Row() {
                  // 机器人圆形头像
                  Text('🤖')
                    .fontSize(20)
                    .width(40)
                    .height(40)
                    .borderRadius(20)
                    .backgroundColor(COLOR_PRIMARY)
                    .textAlign(TextAlign.Center)
                    .margin({ right: 10 })
                    .alignSelf(ItemAlign.Start)

                  Column() {
                    Text(msg.content)
                      .fontSize(FONT_BODY)
                      .fontColor(COLOR_TEXT_DARK)
                      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 12, bottom: 12 })
                      .borderRadius(AI_BUBBLE_RADIUS)
                      .backgroundColor(COLOR_CARD_BG)
                      .constraintSize({ maxWidth: '70%' })
                  }
                  .alignItems(HorizontalAlign.Start)

                  Blank()
                }
                .width('100%')
              } else {
                // 用户消息 - 右对齐，无头像
                Row() {
                  Blank()

                  Column() {
                    Text(msg.content)
                      .fontSize(FONT_BODY)
                      .fontColor('#FFF')
                      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 12, bottom: 12 })
                      .borderRadius(USER_BUBBLE_RADIUS)
                      .backgroundColor(COLOR_PRIMARY)
                      .constraintSize({ maxWidth: '70%' })
                  }
                  .alignItems(HorizontalAlign.End)
                }
                .width('100%')
              }
            }
            .width('100%')
            .margin(this.getBubbleMargin(index))
          })

          // Loading indicator
          if (this.isLoading) {
            Row() {
              Text('🤖')
                .fontSize(20)
                .width(40)
                .height(40)
                .borderRadius(20)
                .backgroundColor(COLOR_PRIMARY)
                .textAlign(TextAlign.Center)
                .margin({ right: 10 })

              Row() {
                Text('●').fontSize(8).fontColor(COLOR_TEXT_MUTED)
                Text('●').fontSize(8).fontColor('#DDD').margin({ left: 4 })
                Text('●').fontSize(8).fontColor('#EEE').margin({ left: 4 })
              }
              .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 14, bottom: 14 })
              .borderRadius(AI_BUBBLE_RADIUS)
              .backgroundColor(COLOR_CARD_BG)

              Blank()
            }
            .width('100%')
            .margin({ top: 16 })
          }

          Blank().height(8)
        }
        .width('100%')
        .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.None)

      // Quick reply tags - 胶囊形边框样式
      Row() {
        Button('我还能花多少')
          .fontSize(FONT_LABEL).height(32).borderRadius(RADIUS_TAG)
          .backgroundColor(COLOR_CARD_BG)
          .fontColor(COLOR_PRIMARY)
          .border({ width: 1, color: COLOR_PRIMARY })
          .padding({ left: 14, right: 14 })
          .onClick(() => { this.inputText = '我还能花多少'; this.sendMessage(); })
        Button('省钱建议')
          .fontSize(FONT_LABEL).height(32).borderRadius(RADIUS_TAG)
          .backgroundColor(COLOR_CARD_BG)
          .fontColor(COLOR_PRIMARY)
          .border({ width: 1, color: COLOR_PRIMARY })
          .padding({ left: 14, right: 14 })
          .margin({ left: 8 })
          .onClick(() => { this.inputText = '给我一些省钱建议'; this.sendMessage(); })
        Button('分析支出')
          .fontSize(FONT_LABEL).height(32).borderRadius(RADIUS_TAG)
          .backgroundColor(COLOR_CARD_BG)
          .fontColor(COLOR_PRIMARY)
          .border({ width: 1, color: COLOR_PRIMARY })
          .padding({ left: 14, right: 14 })
          .margin({ left: 8 })
          .onClick(() => { this.inputText = '帮我分析本月的消费结构'; this.sendMessage(); })
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 10, bottom: 6 })

      // Input area - 白色背景，顶部分割线
      Column() {
        Divider().height(0.5).color(COLOR_DIVIDER).margin({ bottom: 10 })

        Row() {
          TextInput({ placeholder: '输入问题...', text: this.inputText })
            .fontSize(FONT_BODY)
            .height(44)
            .backgroundColor(COLOR_FILTER_BG)
            .borderRadius(RADIUS_BUTTON)
            .padding({ left: 20, right: 20 })
            .layoutWeight(1)
            .onChange((value: string) => { this.inputText = value; })
            .onSubmit(() => { this.sendMessage(); })

          Button('发送')
            .fontSize(FONT_BODY)
            .height(44)
            .padding({ left: 18, right: 18 })
            .borderRadius(RADIUS_BUTTON)
            .backgroundColor(COLOR_PRIMARY)
            .fontColor('#FFF')
            .margin({ left: 10 })
            .onClick(() => { this.sendMessage(); })
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 0, bottom: 12 })
      .backgroundColor(COLOR_CARD_BG)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_AI_BG)
  }
}
