import { BillManager } from '../manager/BillManager';
import { BudgetManager } from '../manager/BudgetManager';
import { Bill, BillType } from '../model/Bill';
import { getCategoryIcon } from '../model/Category';
import { BudgetProgress } from '../components/BudgetProgress';
import { NotificationService } from '../service/NotificationService';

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
      Scroll() {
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

          // Balance card
          Column() {
            Text('本月结余')
              .fontSize(13)
              .fontColor('#999')
              .margin({ bottom: 4 })
            Text(this.formatAmount(this.balance))
              .fontSize(36)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.balance >= 0 ? '#333' : '#FF4757')
              .margin({ bottom: 12 })

            Row() {
              Column() {
                Text('收入').fontSize(11).fontColor('#999')
                Text('¥' + this.monthIncome.toFixed(2))
                  .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#2ED573').margin({ top: 4 })
              }.layoutWeight(1)

              Divider().vertical(true).height(32).color('#E8E8E8')

              Column() {
                Text('支出').fontSize(11).fontColor('#999')
                Text('¥' + this.monthExpense.toFixed(2))
                  .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FF6B6B').margin({ top: 4 })
              }.layoutWeight(1)
            }
            .width('100%').padding({ top: 8 })
          }
          .width('100%').padding(20).borderRadius(16).backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          // Budget progress card
          Column() {
            BudgetProgress({
              used: this.budgetUsed,
              total: this.budgetTotal > 0 ? this.budgetTotal : this.monthIncome * 0.7,
              label: '月度预算'
            })
          }
          .width('100%').padding(16).borderRadius(16).backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          // Recent bills card
          Column() {
            Row() {
              Text('最近账单')
                .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#333')
              Blank()
              Text('查看全部 >')
                .fontSize(12).fontColor('#999')
                .onClick(() => {
                  if (this.onNavigateToBills) {
                    this.onNavigateToBills();
                  }
                })
            }
            .width('100%').margin({ bottom: 12 })

            if (this.recentBills.length === 0) {
              Text('暂无账单，开始记账吧')
                .fontSize(13).fontColor('#CCC').width('100%')
                .textAlign(TextAlign.Center).padding(20)
            }

            ForEach(this.recentBills, (bill: Bill) => {
              this.BillItem(bill)
            })
          }
          .width('100%').padding(16).borderRadius(16).backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          // AI tip card
          Row() {
            Text('🤖').fontSize(20).margin({ right: 8 }).alignSelf(ItemAlign.Start)
            Column() {
              Text('AI 今日提示').fontSize(11).fontColor('#999')
              Text(this.getAITip()).fontSize(13).fontColor('#555')
            }
            .alignItems(HorizontalAlign.Start).layoutWeight(1)
            Text('>').fontSize(16).fontColor('#CCC').alignSelf(ItemAlign.Center)
          }
          .width('100%').padding(14).borderRadius(16).backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 16 })
          .alignItems(VerticalAlign.Top)
          .onClick(() => {
            if (this.onNavigateToAI) {
              this.onNavigateToAI();
            }
          })

          Blank().height(16)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Start)
        .padding({ top: 16, bottom: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FA')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }

  @Builder
  BillItem(bill: Bill) {
    Row() {
      Text(getCategoryIcon(bill.category, bill.type === BillType.EXPENSE))
        .fontSize(22).margin({ right: 10 })
      Column() {
        Text(bill.category).fontSize(14).fontColor('#333')
        if (bill.remark) {
          Text(bill.remark).fontSize(11).fontColor('#BBB').maxLines(1)
        }
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)
      Column() {
        Text((bill.type === BillType.INCOME ? '+' : '-') + '¥' + bill.amount.toFixed(2))
          .fontSize(15).fontWeight(FontWeight.Medium)
          .fontColor(bill.type === BillType.INCOME ? '#2ED573' : '#333')
        Text(this.formatDateShort(bill.date))
          .fontSize(10).fontColor('#CCC')
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%').padding({ top: 10, bottom: 10 })
    .border({ width: { bottom: 0.5 }, color: '#F0F0F0' })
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
      return '⚠️ 本月已超支！建议审视不必要的开支，做好下月预算规划。';
    }
    if (this.budgetTotal > 0 && this.monthExpense / this.budgetTotal > 0.8) {
      return '💡 本月预算已用超过80%，建议控制未来几天的开支节奏。';
    }
    const daily = this.monthExpense / new Date().getDate();
    return `📊 本月日均支出 ¥${daily.toFixed(0)}，保持记账习惯让AI更好地为你分析财务`;
  }
}
