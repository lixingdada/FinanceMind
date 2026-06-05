import { BillManager } from '../manager/BillManager';
import { CategoryData, MonthTrend } from '../model/Bill';
import { getCategoryColor } from '../model/Category';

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
    categoryMap.forEach((amount: number, name: string) => {
      catData.push({ name, amount, color: getCategoryColor(name, true) });
      total += amount;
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

  build() {
    Column() {
      // Title
      Text('财务图表')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333')
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ left: 20, right: 16, top: 24, bottom: 8 })

      // Tab buttons
      Row() {
        Button('分类占比')
          .fontSize(14).height(34).layoutWeight(1).borderRadius(17)
          .backgroundColor(this.selectedTab === 0 ? '#FF6B6B' : '#F0F0F0')
          .fontColor(this.selectedTab === 0 ? '#FFF' : '#666')
          .onClick(() => { this.selectedTab = 0; })
        Button('月度趋势')
          .fontSize(14).height(34).layoutWeight(1).borderRadius(17)
          .backgroundColor(this.selectedTab === 1 ? '#FF6B6B' : '#F0F0F0')
          .fontColor(this.selectedTab === 1 ? '#FFF' : '#666')
          .margin({ left: 8 })
          .onClick(() => { this.selectedTab = 1; })
        Button('收支对比')
          .fontSize(14).height(34).layoutWeight(1).borderRadius(17)
          .backgroundColor(this.selectedTab === 2 ? '#FF6B6B' : '#F0F0F0')
          .fontColor(this.selectedTab === 2 ? '#FFF' : '#666')
          .margin({ left: 8 })
          .onClick(() => { this.selectedTab = 2; })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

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
    .backgroundColor('#F5F6FA')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }

  @Builder
  DonutChart() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Canvas(this.donutCtx)
          .width(220)
          .height(220)
          .onReady(() => { this.drawDonut(); })

        Column() {
          Text('总支出').fontSize(12).fontColor('#999')
          Text('¥' + this.totalExpense.toFixed(2))
            .fontSize(22).fontWeight(FontWeight.Bold).fontColor('#333').margin({ top: 4 })
        }
      }
      .margin({ top: 20, bottom: 20 })

      List() {
        ForEach(this.categoryData, (item: CategoryData) => {
          ListItem() {
            Row() {
              Row().width(12).height(12).borderRadius(6).backgroundColor(item.color).margin({ right: 8 })
              Text(item.name).fontSize(14).fontColor('#333').layoutWeight(1)
              Text('¥' + item.amount.toFixed(2)).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#333')
              Text(this.totalExpense > 0 ? ((item.amount / this.totalExpense) * 100).toFixed(1) + '%' : '0%')
                .fontSize(12).fontColor('#999').width(45).textAlign(TextAlign.End)
            }
            .width('100%').padding({ top: 10, bottom: 10 })
          }
        })
      }
      .width('100%').layoutWeight(1).padding({ left: 16, right: 16 }).scrollBar(BarState.Off)
    }
    .width('100%').layoutWeight(1)
  }

  private drawDonut(): void {
    const ctx = this.donutCtx;
    ctx.clearRect(0, 0, 220, 220);
    const cx = 110;
    const cy = 110;
    const radius = 80;
    const lw = 28;

    if (this.categoryData.length === 0 || this.totalExpense === 0) {
      ctx.lineWidth = lw;
      ctx.strokeStyle = '#F0F0F0';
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
        Row().width(12).height(12).borderRadius(6).backgroundColor('#E57373').margin({ right: 4 })
        Text('支出').fontSize(12).fontColor('#666').margin({ right: 16 })
        Row().width(12).height(12).borderRadius(6).backgroundColor('#2ED573').margin({ right: 4 })
        Text('收入').fontSize(12).fontColor('#666')
      }
      .width('100%').padding({ left: 16, right: 16, top: 2, bottom: 0 })

      Scroll() {
        Canvas(this.lineCtx)
          .width(this.lineChartWidth)
          .height(420)
          .onReady(() => { this.drawLine(); })
      }
      .width('100%')
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)

      if (this.trendData.length === 0) {
        Text('暂无趋势数据').fontSize(13).fontColor('#CCC').width('100%').textAlign(TextAlign.Center).margin({ top: 40 })
      }
    }
    .width('100%').layoutWeight(1).justifyContent(FlexAlign.Start).padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .borderRadius(16).backgroundColor('#FFF').margin({ left: 16, right: 16, top: 8 })
  }

  private drawLine(): void {
    const ctx = this.lineCtx;
    const w = this.lineChartWidth;
    const h = 400;
    const pl = 100;
    const pr = 16;
    const pt = 30;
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

    // Grid
    ctx.strokeStyle = '#EEEEEE';
    ctx.lineWidth = 0.5;
    for (let i = 0; i <= 4; i++) {
      const y = pt + (ch / 4) * i;
      ctx.beginPath();
      ctx.moveTo(pl, y);
      ctx.lineTo(w - pr, y);
      ctx.stroke();
      ctx.fillStyle = '#000';
      ctx.font = 'bold 40px';
      ctx.fillText('¥' + (maxVal * (1 - i / 4)).toFixed(0), 10, y+2 );
    }

    // Expense line
    ctx.strokeStyle = '#E57373';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    for (let i = 0; i < this.trendData.length; i++) {
      const x = pl + (cw / (this.trendData.length - 1)) * i;
      const y = pt + ch - (this.trendData[i].expense / maxVal) * ch;
      if (i === 0) {
        ctx.moveTo(x, y);
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.stroke();

    // Income line
    ctx.strokeStyle = '#2ED573';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    for (let i = 0; i < this.trendData.length; i++) {
      const x = pl + (cw / (this.trendData.length - 1)) * i;
      const y = pt + ch - (this.trendData[i].income / maxVal) * ch;
      if (i === 0) {
        ctx.moveTo(x, y);
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.stroke();

    // X labels
    ctx.fillStyle = '#000';
    ctx.font = 'bold 40px';
    for (let i = 0; i < this.trendData.length; i++) {
      const x = pl + (cw / (this.trendData.length - 1)) * i;
      ctx.fillText(this.trendData[i].month.slice(2), x-15 , h-25);
    }
  }

  @Builder
  BarChart() {
    Column() {
      Canvas(this.barCtx)
        .width('100%')
        .height(440)
        .onReady(() => { this.drawBars(); })

      Row() {
        Column() {
          Text('收入').fontSize(12).fontColor('#999')
          Text('¥' + this.barIncome.toFixed(2)).fontSize(18).fontWeight(FontWeight.Bold).fontColor('#2ED573')
        }.layoutWeight(1)
        Column() {
          Text('支出').fontSize(12).fontColor('#999')
          Text('¥' + this.barExpense.toFixed(2)).fontSize(18).fontWeight(FontWeight.Bold).fontColor('#E57373')
        }.layoutWeight(1)
        Column() {
          Text('结余').fontSize(12).fontColor('#999')
          Text('¥' + this.getBarBalance().toFixed(2)).fontSize(18).fontWeight(FontWeight.Bold)
            .fontColor(this.getBarBalance() >= 0 ? '#333' : '#FF4757')
        }.layoutWeight(1)
      }
      .width('100%').padding({ left: 16, right: 16, top: 2 })
    }
    .width('100%').layoutWeight(1).justifyContent(FlexAlign.Start).padding({ top: 8 })
    .borderRadius(16).backgroundColor('#FFF').margin({ left: 16, right: 16, top: 8 })
  }

  private drawBars(): void {
    const ctx = this.barCtx;
    const w = 340;
    const h = 420;
    const pl = 100;
    const pr = 28;
    const pt = 38;
    const pb = 54;
    const cw = w - pl - pr;
    const ch = h - pt - pb;
    const maxVal = Math.max(this.barIncome, this.barExpense, 1);
    const barWidth = cw / 5; // narrower bars, more spacing

    ctx.clearRect(0, 0, w, h);

    // Grid
    ctx.strokeStyle = '#EEEEEE';
    ctx.lineWidth = 0.5;
    for (let i = 0; i <= 4; i++) {
      const y = pt + (ch / 4) * i;
      ctx.beginPath();
      ctx.moveTo(pl, y);
      ctx.lineTo(w - pr, y);
      ctx.stroke();
      ctx.fillStyle = '#000';
      ctx.font = 'bold 40px';
      ctx.fillText('¥' + (maxVal * (1 - i / 4)).toFixed(0), 20, y );
    }

    // Income bar (centered in left half)
    const x1 = pl + cw / 4 - barWidth / 2;
    const incomeH = (this.barIncome / maxVal) * ch;
    ctx.fillStyle = '#2ED573';
    ctx.fillRect(x1, pt + ch - incomeH, barWidth, incomeH);
    ctx.fillStyle = '#000';
    ctx.font = 'bold 40px';
    ctx.fillText('¥' + this.barIncome.toFixed(0), x1+2, pt + ch - incomeH - 20);

    // Expense bar (centered in right half)
    const x2 = pl + cw * 3 / 4 - barWidth / 2;
    const expenseH = (this.barExpense / maxVal) * ch;
    ctx.fillStyle = '#E57373';
    ctx.fillRect(x2, pt + ch - expenseH, barWidth, expenseH);
    ctx.fillStyle = '#000';
    ctx.font = 'bold 40px';
    ctx.fillText('¥' + this.barExpense.toFixed(0), x2+2, pt + ch - expenseH - 20);

    // Labels
    ctx.fillStyle = '#000';
    ctx.font = 'bold 40px';
    ctx.fillText('收入', x1 + barWidth / 2 -10, h -30);
    ctx.fillText('支出', x2 + barWidth / 2 -10, h -30);
  }
}
