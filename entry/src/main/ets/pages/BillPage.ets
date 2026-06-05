import { router } from '@kit.ArkUI';
import { BillManager } from '../manager/BillManager';
import { Bill, BillType } from '../model/Bill';
import { getCategoryIcon, getCategoryColor } from '../model/Category';

@Entry
@Component
struct BillPage {
  @State bills: Bill[] = [];
  @State allBills: Bill[] = [];
  @State filterMode: number = 0; // 0=日 1=周 2=月
  @State searchText: string = '';
  @State filterType: number = -1; // -1=全部 0=支出 1=收入
  @State yearMonth: string = '';
  private billManager: BillManager = new BillManager(getContext(this));

  aboutToAppear(): void {
    const now = new Date();
    this.yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    this.loadBills();
  }

  onPageShow(): void {
    this.loadBills();
  }

  async loadBills(): Promise<void> {
    this.allBills = await this.billManager.getBillsByMonth(this.yearMonth);
    this.applyFilter();
  }

  applyFilter(): void {
    let result = this.allBills;

    if (this.filterType !== -1) {
      result = result.filter(b => b.type === this.filterType);
    }

    if (this.searchText.trim()) {
      const kw = this.searchText.trim();
      result = result.filter(b =>
        b.category.includes(kw) || b.remark.includes(kw)
      );
    }

    // Date filters
    const now = new Date();
    if (this.filterMode === 0) {
      const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
      result = result.filter(b => b.date === today);
    } else if (this.filterMode === 1) {
      const weekAgo = new Date(now.getTime() - 7 * 86400000);
      const start = `${weekAgo.getFullYear()}-${String(weekAgo.getMonth() + 1).padStart(2, '0')}-${String(weekAgo.getDate()).padStart(2, '0')}`;
      const end = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
      result = result.filter(b => b.date >= start && b.date <= end);
    }

    this.bills = result;
  }

  async deleteBill(id: number): Promise<void> {
    await this.billManager.deleteBill(id);
    this.loadBills();
  }

  getTotalByType(type: number): number {
    return this.bills.filter(b => b.type === type).reduce((sum, b) => sum + b.amount, 0);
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
        Text('账单明细')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
        Row().width(63)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

      // Date filter tabs
      Row() {
        Button('按日')
          .fontSize(13)
          .height(30)
          .padding({ left: 16, right: 16 })
          .borderRadius(15)
          .backgroundColor(this.filterMode === 0 ? '#FF6B6B' : '#F0F0F0')
          .fontColor(this.filterMode === 0 ? '#FFF' : '#666')
          .margin({ right: 8 })
          .onClick(() => { this.filterMode = 0; this.applyFilter(); })
        Button('按周')
          .fontSize(13)
          .height(30)
          .padding({ left: 16, right: 16 })
          .borderRadius(15)
          .backgroundColor(this.filterMode === 1 ? '#FF6B6B' : '#F0F0F0')
          .fontColor(this.filterMode === 1 ? '#FFF' : '#666')
          .margin({ right: 8 })
          .onClick(() => { this.filterMode = 1; this.applyFilter(); })
        Button('按月')
          .fontSize(13)
          .height(30)
          .padding({ left: 16, right: 16 })
          .borderRadius(15)
          .backgroundColor(this.filterMode === 2 ? '#FF6B6B' : '#F0F0F0')
          .fontColor(this.filterMode === 2 ? '#FFF' : '#666')
          .margin({ right: 8 })
          .onClick(() => { this.filterMode = 2; this.applyFilter(); })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      // Summary row
      Row() {
        Column() {
          Text('支出合计')
            .fontSize(11).fontColor('#999')
          Text('¥' + this.getTotalByType(BillType.EXPENSE).toFixed(2))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#FF6B6B')
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text('收入合计')
            .fontSize(11).fontColor('#999')
          Text('¥' + this.getTotalByType(BillType.INCOME).toFixed(2))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#2ED573')
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text('结余')
            .fontSize(11).fontColor('#999')
          Text('¥' + (this.getTotalByType(BillType.INCOME) - this.getTotalByType(BillType.EXPENSE)).toFixed(2))
            .fontSize(16).fontWeight(FontWeight.Bold)
            .fontColor((this.getTotalByType(BillType.INCOME) - this.getTotalByType(BillType.EXPENSE)) >= 0 ? '#333' : '#FF4757')
            .margin({ top: 2 })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      // Search and filter
      Row() {
        TextInput({ placeholder: '搜索分类/备注...', text: this.searchText })
          .fontSize(13)
          .height(36)
          .backgroundColor('#F5F5F5')
          .borderRadius(18)
          .layoutWeight(1)
          .onChange((value: string) => {
            this.searchText = value;
            this.applyFilter();
          })

        Row() {
          Button('全部')
            .fontSize(12).height(28)
            .borderRadius(14)
            .backgroundColor(this.filterType === -1 ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.filterType === -1 ? '#FFF' : '#666')
            .onClick(() => { this.filterType = -1; this.applyFilter(); })
          Button('支出')
            .fontSize(12).height(28)
            .borderRadius(14)
            .backgroundColor(this.filterType === 0 ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.filterType === 0 ? '#FFF' : '#666')
            .margin({ left: 6 })
            .onClick(() => { this.filterType = 0; this.applyFilter(); })
          Button('收入')
            .fontSize(12).height(28)
            .borderRadius(14)
            .backgroundColor(this.filterType === 1 ? '#2ED573' : '#F0F0F0')
            .fontColor(this.filterType === 1 ? '#FFF' : '#666')
            .margin({ left: 6 })
            .onClick(() => { this.filterType = 1; this.applyFilter(); })
        }
        .margin({ left: 8 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      // Bill list
      if (this.bills.length === 0) {
        Column() {
          Text('📋')
            .fontSize(48)
            .margin({ bottom: 12 })
          Text('没有符合条件的账单')
            .fontSize(14)
            .fontColor('#999')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List() {
          ForEach(this.bills, (bill: Bill) => {
            ListItem() {
              Row() {
                Text(getCategoryIcon(bill.category, bill.type === BillType.EXPENSE))
                  .fontSize(24)
                  .margin({ right: 12 })
                Column() {
                  Text(bill.category)
                    .fontSize(14).fontColor('#333')
                  if (bill.remark) {
                    Text(bill.remark)
                      .fontSize(11).fontColor('#BBB').maxLines(1)
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Column() {
                  Text((bill.type === BillType.INCOME ? '+' : '-') + '¥' + bill.amount.toFixed(2))
                    .fontSize(16).fontWeight(FontWeight.Medium)
                    .fontColor(bill.type === BillType.INCOME ? '#2ED573' : '#333')
                  Text(bill.date)
                    .fontSize(10).fontColor('#CCC')
                }
                .alignItems(HorizontalAlign.End)
                .margin({ right: 8 })
              }
              .width('100%')
              .padding(14)
              .borderRadius(12)
              .backgroundColor('#FFF')
              .margin({ bottom: 8 })
              .onClick(() => {
                AlertDialog.show({
                  title: '操作',
                  message: '确定要删除该账单吗？',
                  primaryButton: {
                    value: '删除',
                    action: () => { this.deleteBill(bill.id); }
                  },
                  secondaryButton: {
                    value: '取消',
                    action: () => {}
                  }
                });
              })
            }
          })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6FA')
  }
}
