import { BillManager } from '../manager/BillManager';
import { CategoryData, MonthTrend } from '../model/Bill';
import {
  COLOR_PRIMARY, COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_BODY, COLOR_TEXT_PLACEHOLDER, COLOR_DIVIDER, COLOR_FILTER_BG,
  COLOR_INCOME, COLOR_DANGER, COLOR_INCOME_LIGHT, COLOR_EXPENSE_LIGHT, COLOR_BALANCE_LIGHT,
  SPACING_PAGE_HORIZONTAL, SPACING_CARD_PADDING, RADIUS_CARD, SHADOW_CARD,
  FONT_TITLE, FONT_BODY, FONT_SUBTITLE, FONT_LABEL, LIST_ITEM_HEIGHT
} from '../common/Theme';

interface PointXY {
  x: number;
  y: number;
}

// 柔和色板
const DONUT_COLORS: string[] = ['#FF6B6B', '#FFB347', '#2ECC71', '#45B7D1', '#A29BFE', '#FD79A8', '#00CEC9', '#FDCB6E'];

@Component
export struct ChartContent {
  @State selectedTab: number = 0;
  @State categoryData: CategoryData[] = [];
  @State trendData: MonthTrend[] = [];
  @State barIncome: number = 0;
  @State barExpense: number = 0;
  @State totalExpense: number = 0;
  @State yearMonth: string = '';
  @StorageLink('billRefreshKey') @Watch('onRefreshKeyChange') billRefreshKey: number = 0;
  @State lineChartWidth: number = 340;
  private billManager: BillManager = new BillManager(getContext(this));
  private donutSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private donutCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.donutSettings);
  private lineSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private lineCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.lineSettings);
  private barSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private barCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.barSettings);

  aboutToAppear(): void {
    const now = new Date();
    this.yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    this.loadData();
  }

  onRefreshKeyChange(): void {
    this.loadData();
  }

  async loadData(): Promise<void> {
    const categoryMap = await this.billManager.getCategoryExpenseSummary(this.yearMonth);
    const catData: CategoryData[] = [];
    let total = 0;
    let colorIdx = 0;
    categoryMap.forEach((amount: number, name: string) => {
      catData.push({ name, amount, color: DONUT_COLORS[colorIdx % DONUT_COLORS.length] });
      total += amount;
      colorIdx++;
    });
    catData.sort((a: CategoryData, b: CategoryData) => b.amount - a.amount);
    this.categoryData = catData;
    this.totalExpense = total;

    const months: string[] = [];
    const now = new Date();
    for (let i = 5; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
      months.push(`${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`);
    }
    this.trendData = await this.billManager.getMonthTrends(months);

    const summary = await this.billManager.getMonthSummary(this.yearMonth);
    this.barIncome = summary.income;
    this.barExpense = summary.expense;

    this.updateLineChartWidth();
  }

  private updateLineChartWidth(): void {
    const minSpacing = 70;
    const n = Math.max(2, this.trendData.length);
    const cw = (n - 1) * minSpacing;
    const labelOverflow = 10;
    this.lineChartWidth = Math.max(340, 100 + cw + 16 + labelOverflow);
  }

  getBarBalance(): number {
    return this.barIncome - this.barExpense;
  }

  // 格式化金额：>=1万显示为 "¥XX万"
  formatAxisAmount(val: number): string {
    if (val >= 100000000) {
      return '¥' + (val / 100000000).toFixed(1) + '亿';
    }
    if (val >= 10000) {
      return '¥' + (val / 10000).toFixed(0) + '万';
    }
    return '¥' + val.toFixed(0);
  }

  build() {
    Column() {
      // Title
      Text('财务图表')
        .fontSize(FONT_TITLE)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_DARK)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ left: 20, right: SPACING_PAGE_HORIZONTAL, top: 24, bottom: 8 })

      // Tab - 下划线样式
      Row() {
        Column() {
          Text('分类占比')
            .fontSize(FONT_BODY)
            .fontColor(this.selectedTab === 0 ? COLOR_PRIMARY : COLOR_TEXT_SECONDARY)
            .fontWeight(this.selectedTab === 0 ? FontWeight.Bold : FontWeight.Normal)
            .padding({ bottom: 6 })
          Divider()
            .height(2)
            .width(24)
            .color(this.selectedTab === 0 ? COLOR_PRIMARY : 'transparent')
        }
        .onClick(() => { this.selectedTab = 0; })
        .layoutWeight(1)

        Column() {
          Text('月度趋势')
            .fontSize(FONT_BODY)
            .fontColor(this.selectedTab === 1 ? COLOR_PRIMARY : COLOR_TEXT_SECONDARY)
            .fontWeight(this.selectedTab === 1 ? FontWeight.Bold : FontWeight.Normal)
            .padding({ bottom: 6 })
          Divider()
            .height(2)
            .width(24)
            .color(this.selectedTab === 1 ? COLOR_PRIMARY : 'transparent')
        }
        .onClick(() => { this.selectedTab = 1; })
        .layoutWeight(1)

        Column() {
          Text('收支对比')
            .fontSize(FONT_BODY)
            .fontColor(this.selectedTab === 2 ? COLOR_PRIMARY : COLOR_TEXT_SECONDARY)
            .fontWeight(this.selectedTab === 2 ? FontWeight.Bold : FontWeight.Normal)
            .padding({ bottom: 6 })
          Divider()
            .height(2)
            .width(24)
            .color(this.selectedTab === 2 ? COLOR_PRIMARY : 'transparent')
        }
        .onClick(() => { this.selectedTab = 2; })
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 32, right: 32, top: 12, bottom: 4 })
      .border({ width: { bottom: 0.5 }, color: COLOR_DIVIDER })

      // Chart area
      if (this.selectedTab === 0) {
        this.DonutChart()
      } else if (this.selectedTab === 1) {
        this.LineChart()
      } else {
        this.BarChart()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }

  @Builder
  DonutChart() {
    Column() {
      // 环形图 - 屏幕宽60%
      Stack({ alignContent: Alignment.Center }) {
        Canvas(this.donutCtx)
          .width(200)
          .height(200)
          .onReady(() => { this.drawDonut(); })

        Column() {
          Text('总支出')
            .fontSize(FONT_LABEL)
            .fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + this.totalExpense.toFixed(2))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_DARK)
            .margin({ top: 2 })
        }
      }
      .margin({ top: 16, bottom: 16 })

      // 分类图例列表
      List() {
        ForEach(this.categoryData, (item: CategoryData) => {
          ListItem() {
            Row() {
              // 左圆点
              Row()
                .width(10)
                .height(10)
                .borderRadius(5)
                .backgroundColor(item.color)
                .margin({ right: 10 })

              Text(item.name)
                .fontSize(FONT_BODY)
                .fontColor(COLOR_TEXT_DARK)
                .layoutWeight(1)

              Text('¥' + item.amount.toFixed(2))
                .fontSize(FONT_BODY)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_DARK)
                .margin({ right: 8 })

              Text(this.totalExpense > 0 ? ((item.amount / this.totalExpense) * 100).toFixed(1) + '%' : '0%')
                .fontSize(FONT_LABEL)
                .fontColor(COLOR_TEXT_SECONDARY)
                .width(42)
                .textAlign(TextAlign.End)
            }
            .width('100%')
            .height(LIST_ITEM_HEIGHT)
            .alignItems(VerticalAlign.Center)
            .border({ width: { bottom: 0.5 }, color: COLOR_FILTER_BG })
          }
        })
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 20, right: 20 })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .layoutWeight(1)
  }

  private drawDonut(): void {
    const ctx = this.donutCtx;
    ctx.clearRect(0, 0, 200, 200);
    const cx = 100;
    const cy = 100;
    const radius = 70;
    const lw = 24;

    if (this.categoryData.length === 0 || this.totalExpense === 0) {
      ctx.lineWidth = lw;
      ctx.strokeStyle = '#F0F0F0'; // grid color
      ctx.beginPath();
      ctx.arc(cx, cy, radius, 0, 2 * Math.PI);
      ctx.stroke();
      return;
    }

    let startAngle = -Math.PI / 2;
    for (const item of this.categoryData) {
      const sweep = (item.amount / this.totalExpense) * 2 * Math.PI;
      ctx.lineWidth = lw;
      ctx.lineCap = 'butt';
      ctx.strokeStyle = item.color;
      ctx.beginPath();
      ctx.arc(cx, cy, radius, startAngle, startAngle + sweep);
      ctx.stroke();
      startAngle += sweep;
    }
  }

  @Builder
  LineChart() {
    Column() {
      Row() {
        Row().width(10).height(10).borderRadius(5).backgroundColor(COLOR_PRIMARY).margin({ right: 4 })
        Text('支出').fontSize(FONT_LABEL).fontColor(COLOR_TEXT_BODY).margin({ right: 16 })
        Row().width(10).height(10).borderRadius(5).backgroundColor(COLOR_INCOME).margin({ right: 4 })
        Text('收入').fontSize(FONT_LABEL).fontColor(COLOR_TEXT_BODY)
      }
      .width('100%').padding({ left: 16, right: 16, top: 12, bottom: 4 })

      if (this.trendData.length < 2) {
        Text('数据不足，需要至少2个月数据')
          .fontSize(FONT_SUBTITLE).fontColor(COLOR_TEXT_PLACEHOLDER).width('100%')
          .textAlign(TextAlign.Center).margin({ top: 40 })
        Blank()
      } else {
        Scroll() {
          Canvas(this.lineCtx)
            .width(this.lineChartWidth)
            .height(380)
            .onReady(() => { this.drawLine(); })
        }
        .width('100%')
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%').layoutWeight(1)
    .borderRadius(RADIUS_CARD).backgroundColor(COLOR_CARD_BG)
    .shadow(SHADOW_CARD)
    .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8, bottom: 8 })
  }

  private drawLine(): void {
    const ctx = this.lineCtx;
    const w = this.lineChartWidth;
    const h = 360;
    const pl = 60;
    const pr = 16;
    const pt = 20;
    const pb = 52;
    const cw = (this.trendData.length - 1) * 70;
    const ch = h - pt - pb;

    ctx.clearRect(0, 0, w, h);
    if (this.trendData.length < 2) {
      return;
    }

    let maxVal = 1;
    for (const d of this.trendData) {
      maxVal = Math.max(maxVal, d.income, d.expense);
    }
    // Round up maxVal to a nice number
    const magnitude = Math.pow(10, Math.floor(Math.log10(maxVal)));
    maxVal = Math.ceil(maxVal / magnitude) * magnitude;
    if (maxVal === 0) {
      maxVal = magnitude;
    }

    // Grid
    ctx.strokeStyle = '#F0F0F0'; // grid color
    ctx.lineWidth = 0.5;
    for (let i = 0; i <= 4; i++) {
      const y = pt + (ch / 4) * i;
      ctx.beginPath();
      ctx.moveTo(pl, y);
      ctx.lineTo(w - pr, y);
      ctx.stroke();
      ctx.fillStyle = '#999';
      ctx.font = '35px sans-serif';
      const val = maxVal * (1 - i / 4);
      ctx.textAlign = 'right';
      ctx.fillText(this.formatAxisAmount(val), pl - 6, y + 4);
    }

    // Expense gradient fill
    const expensePoints: PointXY[] = [];
    for (let i = 0; i < this.trendData.length; i++) {
      const x = pl + (cw / (this.trendData.length - 1)) * i;
      const y = pt + ch - (this.trendData[i].expense / maxVal) * ch;
      const pe: PointXY = { x: x, y: y };
      expensePoints.push(pe);
    }
    // Gradient fill for expense
    ctx.beginPath();
    ctx.moveTo(expensePoints[0].x, pt + ch);
    for (const p of expensePoints) {
      ctx.lineTo(p.x, p.y);
    }
    ctx.lineTo(expensePoints[expensePoints.length - 1].x, pt + ch);
    ctx.closePath();
    const expenseGradient = ctx.createLinearGradient(0, pt, 0, pt + ch);
    expenseGradient.addColorStop(0, 'rgba(255,107,107,0.25)');
    expenseGradient.addColorStop(1, 'rgba(255,107,107,0.02)');
    ctx.fillStyle = expenseGradient;
    ctx.fill();

    // Income gradient fill
    const incomePoints: PointXY[] = [];
    for (let i = 0; i < this.trendData.length; i++) {
      const x = pl + (cw / (this.trendData.length - 1)) * i;
      const y = pt + ch - (this.trendData[i].income / maxVal) * ch;
      const pi: PointXY = { x: x, y: y };
      incomePoints.push(pi);
    }
    ctx.beginPath();
    ctx.moveTo(incomePoints[0].x, pt + ch);
    for (const p of incomePoints) {
      ctx.lineTo(p.x, p.y);
    }
    ctx.lineTo(incomePoints[incomePoints.length - 1].x, pt + ch);
    ctx.closePath();
    const incomeGradient = ctx.createLinearGradient(0, pt, 0, pt + ch);
    incomeGradient.addColorStop(0, 'rgba(46,204,113,0.25)');
    incomeGradient.addColorStop(1, 'rgba(46,204,113,0.02)');
    ctx.fillStyle = incomeGradient;
    ctx.fill();

    // Expense line - 2px
    ctx.strokeStyle = '#FF6B6B';
    ctx.lineWidth = 2;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.beginPath();
    for (let i = 0; i < expensePoints.length; i++) {
      if (i === 0) {
        ctx.moveTo(expensePoints[i].x, expensePoints[i].y);
      } else {
        ctx.lineTo(expensePoints[i].x, expensePoints[i].y);
      }
    }
    ctx.stroke();

    // Income line - 2px
    ctx.strokeStyle = '#2ECC71';
    ctx.lineWidth = 2;
    ctx.beginPath();
    for (let i = 0; i < incomePoints.length; i++) {
      if (i === 0) {
        ctx.moveTo(incomePoints[i].x, incomePoints[i].y);
      } else {
        ctx.lineTo(incomePoints[i].x, incomePoints[i].y);
      }
    }
    ctx.stroke();

    // Dot markers
    for (const p of expensePoints) {
      ctx.fillStyle = '#FF6B6B';
      ctx.beginPath();
      ctx.arc(p.x, p.y, 3, 0, 2 * Math.PI);
      ctx.fill();
    }
    for (const p of incomePoints) {
      ctx.fillStyle = '#2ECC71';
      ctx.beginPath();
      ctx.arc(p.x, p.y, 3, 0, 2 * Math.PI);
      ctx.fill();
    }

    // X labels
    ctx.fillStyle = '#999';
    ctx.font = '35px sans-serif';
    ctx.textAlign = 'center';
    for (let i = 0; i < this.trendData.length; i++) {
      const x = pl + (cw / (this.trendData.length - 1)) * i;
      ctx.fillText(this.trendData[i].month.slice(2), x, h - 28);
    }
  }

  @Builder
  BarChart() {
    Column() {
      Canvas(this.barCtx)
        .width('100%')
        .height(340)
        .onReady(() => { this.drawBars(); })

      // 三列卡片样式汇总 - 垂直并列
      Column({ space: 10 }) {
        Column() {
          Text('收入')
            .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + this.barIncome.toFixed(2))
            .fontSize(FONT_BODY).fontWeight(FontWeight.Bold).fontColor(COLOR_INCOME)
            .margin({ top: 4 })
        }
        .width('100%')
        .padding(12)
        .borderRadius(RADIUS_CARD)
        .backgroundColor(COLOR_INCOME_LIGHT)

        Column() {
          Text('支出')
            .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + this.barExpense.toFixed(2))
            .fontSize(FONT_BODY).fontWeight(FontWeight.Bold).fontColor(COLOR_PRIMARY)
            .margin({ top: 4 })
        }
        .width('100%')
        .padding(12)
        .borderRadius(RADIUS_CARD)
        .backgroundColor(COLOR_EXPENSE_LIGHT)

        Column() {
          Text('结余')
            .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY)
          Text('¥' + this.getBarBalance().toFixed(2))
            .fontSize(FONT_BODY).fontWeight(FontWeight.Bold)
            .fontColor(this.getBarBalance() >= 0 ? COLOR_TEXT_DARK : COLOR_DANGER)
            .margin({ top: 4 })
        }
        .width('100%')
        .padding(12)
        .borderRadius(RADIUS_CARD)
        .backgroundColor(COLOR_BALANCE_LIGHT)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 0, bottom: 12 })
    }
    .width('100%').layoutWeight(1)
    .borderRadius(RADIUS_CARD).backgroundColor(COLOR_CARD_BG)
    .shadow(SHADOW_CARD)
    .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8, bottom: 8 })
  }

  private drawBars(): void {
    const ctx = this.barCtx;
    const w = 340;
    const h = 320;
    const pl = 55;
    const pr = 28;
    const pt = 20;
    const pb = 54;
    const cw = w - pl - pr;
    const ch = h - pt - pb;
    const maxVal = Math.max(this.barIncome, this.barExpense, 1);
    const barW = 44;

    ctx.clearRect(0, 0, w, h);

    // Grid
    ctx.strokeStyle = '#F0F0F0'; // grid color
    ctx.lineWidth = 0.5;
    for (let i = 0; i <= 4; i++) {
      const y = pt + (ch / 4) * i;
      ctx.beginPath();
      ctx.moveTo(pl, y);
      ctx.lineTo(w - pr, y);
      ctx.stroke();
      ctx.fillStyle = '#999';
      ctx.font = '35px sans-serif';
      ctx.textAlign = 'right';
      const val = maxVal * (1 - i / 4);
      ctx.fillText(this.formatAxisAmount(val), pl - 6, y + 4);
    }

    // Income bar (left) - 圆角顶部
    const x1 = pl + cw / 4 - barW / 2;
    const incomeH = Math.max((this.barIncome / maxVal) * ch, 2);
    this.drawRoundedTopBar(ctx, x1, pt + ch - incomeH, barW, incomeH, '#2ECC71');

    // Income amount above
    ctx.fillStyle = '#2ECC71';
    ctx.font = 'bold 35px sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText( this.formatAxisAmount(this.barIncome), x1 + barW / 2, pt + ch - incomeH - 8);

    // Expense bar (right) - 圆角顶部
    const x2 = pl + cw * 3 / 4 - barW / 2;
    const expenseH = Math.max((this.barExpense / maxVal) * ch, 2);
    this.drawRoundedTopBar(ctx, x2, pt + ch - expenseH, barW, expenseH, '#FF6B6B');

    // Expense amount above
    ctx.fillStyle = '#FF6B6B';
    ctx.font = 'bold 35px sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText( this.formatAxisAmount(this.barExpense), x2 + barW / 2, pt + ch - expenseH - 8);

    // Labels
    ctx.fillStyle = '#666';
    ctx.font = '35px sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('收入', x1 + barW / 2, h - 28);
    ctx.fillText('支出', x2 + barW / 2, h - 28);
  }

  private drawRoundedTopBar(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, color: string): void {
    const r = 4;
    ctx.fillStyle = color;
    ctx.beginPath();
    // Bottom-left
    ctx.moveTo(x, y + h);
    ctx.lineTo(x, y + r);
    // Top-left corner
    ctx.arcTo(x, y, x + r, y, r);
    // Top edge
    ctx.lineTo(x + w - r, y);
    // Top-right corner
    ctx.arcTo(x + w, y, x + w, y + r, r);
    // Right edge
    ctx.lineTo(x + w, y + h);
    ctx.closePath();
    ctx.fill();
  }
}
