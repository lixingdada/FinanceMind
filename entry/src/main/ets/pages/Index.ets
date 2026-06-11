import { BillManager } from '../manager/BillManager';
import { BudgetManager } from '../manager/BudgetManager';
import { Bill, BillType } from '../model/Bill';
import { getCategoryIcon } from '../model/Category';
import { BudgetProgress } from '../components/BudgetProgress';
import { NotificationService } from '../service/NotificationService';
import {
  COLOR_PRIMARY, COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_PLACEHOLDER, COLOR_TEXT_BODY, COLOR_TEXT_MUTED, COLOR_DIVIDER,
  COLOR_INCOME, COLOR_ICON_BG, COLOR_GRADIENT_END,
  SPACING_CARD_PADDING, SPACING_CARD_MARGIN_BOTTOM, SPACING_PAGE_HORIZONTAL,
  RADIUS_CARD, SHADOW_CARD, SHADOW_GRADIENT,
  FONT_TITLE, FONT_BODY, FONT_SUBTITLE, FONT_LABEL
} from '../common/Theme';

@Component
export struct IndexPage {
  @State balance: number = 0;
  @State monthIncome: number = 0;
  @State monthExpense: number = 0;
  @State budgetUsed: number = 0;
  @State budgetTotal: number = 0;
  @State recentBills: Bill[] = [];
  @State yearMonth: string = '';
  @State displayBalance: number = 0;
  @StorageLink('billRefreshKey') @Watch('onRefreshKeyChange') billRefreshKey: number = 0;
  onNavigateToAI?: () => void;
  onNavigateToBills?: () => void;
  private billManager: BillManager = new BillManager(getContext(this));
  private budgetManager: BudgetManager = new BudgetManager(getContext(this));

  aboutToAppear(): void {
    const now = new Date();
    this.yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    this.refreshData();
  }

  onPageShow(): void {
    this.refreshData();
  }

  onRefreshKeyChange(): void {
    this.refreshData();
  }

  async refreshData(): Promise<void> {
    const summary = await this.billManager.getMonthSummary(this.yearMonth);
    this.monthIncome = summary.income;
    this.monthExpense = summary.expense;
    this.balance = this.monthIncome - this.monthExpense;
    this.budgetUsed = this.monthExpense;

    this.budgetTotal = await this.budgetManager.getTotalBudget(this.yearMonth);

    const allBills = await this.billManager.getBillsByMonth(this.yearMonth);
    this.recentBills = allBills.slice(0, 5);

    // 记账后检查预算，必要时推送通知
    const notifier = new NotificationService(getContext(this));
    notifier.checkAfterBillAdded();

    animateTo({ duration: 800, curve: Curve.EaseOut }, () => {
      this.displayBalance = this.balance;
    });
  }

  formatAmount(amount: number): string {
    const sign = amount >= 0 ? '' : '-';
    return sign + '¥' + Math.abs(amount).toFixed(2);
  }

  getChineseMonth(ym: string): string {
    const parts = ym.split('-');
    return `${parts[0]}年${parseInt(parts[1])}月`;
  }

  build() {
    Column() {
      Column() {
        // Header - month title only
        // Row() {
        //   Text(this.getChineseMonth(this.yearMonth))
        //     .fontSize(18)
        //     .fontWeight(FontWeight.Bold)
        //     .fontColor('#333')
        // }
        // .width('100%')
        // .padding({ left: 20, right: 20, top: 24, bottom: 12 })

        // Balance card - 主色渐变背景
          Column() {
            Text('本月结余')
              .fontSize(FONT_SUBTITLE)
              .fontColor('rgba(255,255,255,0.8)')
              .margin({ bottom: 4 })
            Text(this.formatAmount(this.balance))
              .fontSize(40)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFF')
              .margin({ bottom: 16 })

            // 收入/支出并排卡片
            Row({ space: 12 }) {
              Column() {
                Text('收入')
                  .fontSize(FONT_LABEL)
                  .fontColor('rgba(255,255,255,0.7)')
                Text('¥' + this.monthIncome.toFixed(2))
                  .fontSize(FONT_TITLE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFF')
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .padding(12)
              .borderRadius(12)
              .backgroundColor('rgba(255,255,255,0.2)')

              Column() {
                Text('支出')
                  .fontSize(FONT_LABEL)
                  .fontColor('rgba(255,255,255,0.7)')
                Text('¥' + this.monthExpense.toFixed(2))
                  .fontSize(FONT_TITLE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFF')
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .padding(12)
              .borderRadius(12)
              .backgroundColor('rgba(255,255,255,0.2)')
            }
            .width('100%')
          }
          .width('100%')
          .padding(SPACING_CARD_PADDING)
          .borderRadius(RADIUS_CARD)
          .linearGradient({
            direction: GradientDirection.Bottom,
            colors: [[COLOR_PRIMARY, 0.0], [COLOR_GRADIENT_END, 1.0]]
          })
          .shadow(SHADOW_GRADIENT)
          .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: SPACING_CARD_MARGIN_BOTTOM })

          // Budget progress card
          Column() {
            BudgetProgress({
              used: this.budgetUsed,
              total: this.budgetTotal > 0 ? this.budgetTotal : this.monthIncome * 0.7,
              label: '月度预算'
            })
          }
          .width('100%').padding(SPACING_CARD_PADDING).borderRadius(RADIUS_CARD).backgroundColor(COLOR_CARD_BG)
          .shadow(SHADOW_CARD)
          .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: SPACING_CARD_MARGIN_BOTTOM })

          // Recent bills card - 最多显示3条
          Column() {
            Row() {
              Text('最近账单')
                .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold).fontColor(COLOR_TEXT_DARK)
              Blank()
              Text('查看全部 >')
                .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
                .onClick(() => {
                  if (this.onNavigateToBills) {
                    this.onNavigateToBills();
                  }
                })
            }
            .width('100%').margin({ bottom: 10 })

            if (this.recentBills.length === 0) {
              Text('暂无账单，开始记账吧')
                .fontSize(FONT_SUBTITLE).fontColor(COLOR_TEXT_PLACEHOLDER).width('100%')
                .textAlign(TextAlign.Center).padding(SPACING_CARD_PADDING)
            }

            ForEach(this.recentBills.slice(0, 3), (bill: Bill) => {
              this.BillItem(bill)
            })
          }
          .width('100%').padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING, top: 14, bottom: 10 }).borderRadius(RADIUS_CARD).backgroundColor(COLOR_CARD_BG)
          .shadow(SHADOW_CARD)
          .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: SPACING_CARD_MARGIN_BOTTOM })

          // AI tip card - 左侧主色边框卡片样式
          Column() {
            // 标题行
            Row() {
              Text('AI 今日提醒')
                .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold).fontColor(COLOR_TEXT_DARK)
              Blank()
              Text('立即咨询 >')
                .fontSize(FONT_LABEL).fontColor(COLOR_PRIMARY)
                .onClick(() => {
                  if (this.onNavigateToAI) {
                    this.onNavigateToAI();
                  }
                })
            }
            .width('100%').margin({ bottom: 10 })

            // 提示内容 - 左侧主色竖条
            Row() {
              Row()
                .width(3)
                .height(36)
                .borderRadius(1.5)
                .backgroundColor(COLOR_PRIMARY)
                .margin({ right: 10 })

              Text(this.getAITip())
                .fontSize(FONT_SUBTITLE)
                .fontColor(COLOR_TEXT_BODY)
                .lineHeight(20)
                .layoutWeight(1)
                .maxLines(2)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              if (this.onNavigateToAI) {
                this.onNavigateToAI();
              }
            })
          }
          .width('100%')
          .padding(SPACING_CARD_PADDING)
          .borderRadius(RADIUS_CARD)
          .backgroundColor(COLOR_CARD_BG)
          .shadow(SHADOW_CARD)
          .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: SPACING_CARD_MARGIN_BOTTOM })

        // 底部留白 = 导航栏高度(56) + 16px，避免内容被遮挡
        Blank().height(72)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: 16, bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }

  @Builder
  BillItem(bill: Bill) {
    Row() {
      // 图标 - 紧凑圆形背景
      Text(getCategoryIcon(bill.category, bill.type === BillType.EXPENSE))
        .fontSize(16)
        .width(34)
        .height(34)
        .borderRadius(17)
        .backgroundColor(COLOR_ICON_BG)
        .textAlign(TextAlign.Center)
        .margin({ right: 10 })

      Column() {
        Text(bill.category).fontSize(FONT_BODY).fontColor(COLOR_TEXT_DARK)
        if (bill.remark) {
          Text(bill.remark).fontSize(FONT_LABEL).fontColor(COLOR_TEXT_MUTED).maxLines(1)
        }
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Column() {
        Text((bill.type === BillType.INCOME ? '+' : '-') + '¥' + bill.amount.toFixed(2))
          .fontSize(FONT_BODY).fontWeight(FontWeight.Medium)
          .fontColor(bill.type === BillType.INCOME ? COLOR_INCOME : COLOR_TEXT_DARK)
        Text(this.formatDateShort(bill.date))
          .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
    .border({ width: { bottom: 0.5 }, color: COLOR_DIVIDER })
  }

  formatDateShort(dateStr: string): string {
    const today = new Date();
    const y = today.getFullYear();
    const m = String(today.getMonth() + 1).padStart(2, '0');
    const d = String(today.getDate()).padStart(2, '0');
    const todayStr = `${y}-${m}-${d}`;
    if (dateStr === todayStr) return '今天';
    const yesterday = new Date(today.getTime() - 86400000);
    const y2 = yesterday.getFullYear();
    const m2 = String(yesterday.getMonth() + 1).padStart(2, '0');
    const d2 = String(yesterday.getDate()).padStart(2, '0');
    if (dateStr === `${y2}-${m2}-${d2}`) return '昨天';
    return dateStr.slice(5);
  }

  getAITip(): string {
    if (this.monthExpense === 0) return '本月暂无支出记录，开始记账获取AI分析建议吧~';
    if (this.budgetTotal > 0 && this.monthExpense / this.budgetTotal > 1) {
      return '⚠️本月已超支！建议审视不必要的开支，做好下月规划';
    }
    if (this.budgetTotal > 0 && this.monthExpense / this.budgetTotal > 0.8) {
      return '💡本月预算已用超过80%，建议控制未来几天开支';
    }
    const daily = this.monthExpense / new Date().getDate();
    return `📊本月日均支出 ¥${daily.toFixed(0)}，建议保持记账习惯`;
  }
}
