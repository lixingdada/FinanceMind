import { router } from '@kit.ArkUI';
import { BillManager } from '../manager/BillManager';
import { Bill, BillType } from '../model/Bill';
import { getCategoryIcon, getCategoryColor } from '../model/Category';
import {
  COLOR_PRIMARY, COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_MUTED, COLOR_DIVIDER, COLOR_FILTER_BG, COLOR_INCOME, COLOR_DANGER,
  COLOR_ICON_BG, SPACING_PAGE_HORIZONTAL, SPACING_CARD_PADDING, RADIUS_CARD,
  RADIUS_TAG, RADIUS_SMALL_BTN, RADIUS_BUTTON, SHADOW_CARD,
  FONT_TITLE, FONT_BODY, FONT_SUBTITLE, FONT_LABEL, ICON_MEDIUM, BILL_ITEM_HEIGHT
} from '../common/Theme';

interface BillGroup {
  date: string;
  bills: Bill[];
}

@Entry
@Component
struct BillPage {
  @State billGroups: BillGroup[] = [];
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

    // Sort by date descending, then group by date
    result.sort((a, b) => b.date.localeCompare(a.date));

    const groups: BillGroup[] = [];
    let currentDate = '';
    for (const bill of result) {
      if (bill.date !== currentDate) {
        currentDate = bill.date;
        groups.push({ date: currentDate, bills: [] });
      }
      groups[groups.length - 1].bills.push(bill);
    }
    this.billGroups = groups;
  }

  async deleteBill(id: number): Promise<void> {
    await this.billManager.deleteBill(id);
    this.loadBills();
  }

  getTotalByType(type: number): number {
    const allBills: Bill[] = [];
    this.billGroups.forEach(g => allBills.push(...g.bills));
    return allBills.filter(b => b.type === type).reduce((sum, b) => sum + b.amount, 0);
  }

  formatGroupDate(dateStr: string): string {
    const today = new Date();
    const y = today.getFullYear();
    const m = String(today.getMonth() + 1).padStart(2, '0');
    const d = String(today.getDate()).padStart(2, '0');
    if (dateStr === `${y}-${m}-${d}`) return '今天';
    const yesterday = new Date(today.getTime() - 86400000);
    const y2 = yesterday.getFullYear();
    const m2 = String(yesterday.getMonth() + 1).padStart(2, '0');
    const d2 = String(yesterday.getDate()).padStart(2, '0');
    if (dateStr === `${y2}-${m2}-${d2}`) return '昨天';
    // Format as MM月DD日 周X
    const parts = dateStr.split('-');
    const date = new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]));
    const weekdays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
    return `${parseInt(parts[1])}月${parseInt(parts[2])}日 ${weekdays[date.getDay()]}`;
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
        Text('账单明细')
          .fontSize(FONT_TITLE)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Row().width(63)
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: SPACING_CARD_PADDING, bottom: 8 })

      // Summary card - 白色卡片三列加分割线
      Row() {
        Column() {
          Text('支出').fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + this.getTotalByType(BillType.EXPENSE).toFixed(2))
            .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold).fontColor(COLOR_PRIMARY)
            .margin({ top: 4 })
        }
        .layoutWeight(1)

        Divider().vertical(true).height(32).color(COLOR_DIVIDER)

        Column() {
          Text('收入').fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + this.getTotalByType(BillType.INCOME).toFixed(2))
            .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold).fontColor(COLOR_INCOME)
            .margin({ top: 4 })
        }
        .layoutWeight(1)

        Divider().vertical(true).height(32).color(COLOR_DIVIDER)

        Column() {
          Text('结余').fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + (this.getTotalByType(BillType.INCOME) - this.getTotalByType(BillType.EXPENSE)).toFixed(2))
            .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold)
            .fontColor((this.getTotalByType(BillType.INCOME) - this.getTotalByType(BillType.EXPENSE)) >= 0 ? COLOR_TEXT_DARK : COLOR_DANGER)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .padding(SPACING_CARD_PADDING)
      .borderRadius(RADIUS_CARD)
      .backgroundColor(COLOR_CARD_BG)
      .shadow(SHADOW_CARD)
      .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8, bottom: SPACING_CARD_PADDING })

      // Date filter tabs - 胶囊形整体
      Row() {
        Row() {
          Button('本日')
            .fontSize(FONT_LABEL).height(30)
            .padding({ left: 14, right: 14 })
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.filterMode === 0 ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.filterMode === 0 ? '#FFF' : COLOR_TEXT_SECONDARY)
            .onClick(() => { this.filterMode = 0; this.applyFilter(); })
          Button('本周')
            .fontSize(FONT_LABEL).height(30)
            .padding({ left: 14, right: 14 })
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.filterMode === 1 ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.filterMode === 1 ? '#FFF' : COLOR_TEXT_SECONDARY)
            .margin({ left: 4 })
            .onClick(() => { this.filterMode = 1; this.applyFilter(); })
          Button('本月')
            .fontSize(FONT_LABEL).height(30)
            .padding({ left: 14, right: 14 })
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.filterMode === 2 ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.filterMode === 2 ? '#FFF' : COLOR_TEXT_SECONDARY)
            .margin({ left: 4 })
            .onClick(() => { this.filterMode = 2; this.applyFilter(); })
        }
        .padding(3)
        .borderRadius(RADIUS_TAG)
        .backgroundColor(COLOR_FILTER_BG)
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: 10 })

      // Search and filter - 搜索圆角24px
      Row() {
        TextInput({ placeholder: '搜索分类/备注...', text: this.searchText })
          .fontSize(FONT_SUBTITLE)
          .height(40)
          .backgroundColor(COLOR_FILTER_BG)
          .borderRadius(RADIUS_BUTTON)
          .layoutWeight(1)
          .onChange((value: string) => {
            this.searchText = value;
            this.applyFilter();
          })

        Row() {
          Button('全部')
            .fontSize(FONT_LABEL).height(30)
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.filterType === -1 ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.filterType === -1 ? '#FFF' : COLOR_TEXT_SECONDARY)
            .onClick(() => { this.filterType = -1; this.applyFilter(); })
          Button('支出')
            .fontSize(FONT_LABEL).height(30)
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.filterType === 0 ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.filterType === 0 ? '#FFF' : COLOR_TEXT_SECONDARY)
            .margin({ left: 6 })
            .onClick(() => { this.filterType = 0; this.applyFilter(); })
          Button('收入')
            .fontSize(FONT_LABEL).height(30)
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.filterType === 1 ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.filterType === 1 ? '#FFF' : COLOR_TEXT_SECONDARY)
            .margin({ left: 6 })
            .onClick(() => { this.filterType = 1; this.applyFilter(); })
        }
        .margin({ left: 10 })
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: 10 })

      // Bill list with date groups
      if (this.billGroups.length === 0) {
        Column() {
          Text('📋')
            .fontSize(48)
            .margin({ bottom: 12 })
          Text('没有符合条件的账单')
            .fontSize(FONT_BODY)
            .fontColor(COLOR_TEXT_SECONDARY)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            ForEach(this.billGroups, (group: BillGroup) => {
              Column() {
                // Date group header
                Row() {
                  Text(this.formatGroupDate(group.date))
                    .fontSize(FONT_LABEL)
                    .fontColor(COLOR_TEXT_SECONDARY)
                  Blank()
                  Text(`共${group.bills.length}笔`)
                    .fontSize(FONT_LABEL)
                    .fontColor(COLOR_TEXT_MUTED)
                }
                .width('100%')
                .padding({ left: 4, right: 4, top: SPACING_CARD_PADDING, bottom: 8 })

                // Bills in group
                ForEach(group.bills, (bill: Bill) => {
                  Row() {
                    // 图标 - 白色圆形背景 ICON_MEDIUM
                    Text(getCategoryIcon(bill.category, bill.type === BillType.EXPENSE))
                      .fontSize(22)
                      .width(ICON_MEDIUM)
                      .height(ICON_MEDIUM)
                      .borderRadius(ICON_MEDIUM / 2)
                      .backgroundColor(COLOR_ICON_BG)
                      .textAlign(TextAlign.Center)
                      .margin({ right: 12 })

                    Column() {
                      Text(bill.category)
                        .fontSize(FONT_BODY).fontColor(COLOR_TEXT_DARK)
                      if (bill.remark) {
                        Text(bill.remark)
                          .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_MUTED).maxLines(1)
                          .margin({ top: 2 })
                      }
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    Column() {
                      Text((bill.type === BillType.INCOME ? '+' : '-') + '¥' + bill.amount.toFixed(2))
                        .fontSize(FONT_BODY).fontWeight(FontWeight.Bold)
                        .fontColor(bill.type === BillType.INCOME ? COLOR_INCOME : COLOR_TEXT_DARK)
                      Text(bill.date)
                        .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
                        .margin({ top: 2 })
                    }
                    .alignItems(HorizontalAlign.End)
                  }
                  .width('100%')
                  .height(BILL_ITEM_HEIGHT)
                  .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
                  .borderRadius(12)
                  .backgroundColor(COLOR_CARD_BG)
                  .alignItems(VerticalAlign.Center)
                  .margin({ bottom: 6 })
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
                })
              }
              .width('100%')
            })
            Blank().height(12)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Start)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
