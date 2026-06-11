import { COLOR_PRIMARY, COLOR_DANGER, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY, COLOR_DIVIDER, FONT_BODY, FONT_SUBTITLE, FONT_LABEL } from '../common/Theme';

@Component
export struct BudgetProgress {
  @Prop used: number = 0;
  @Prop total: number = 1000;
  @Prop label: string = '月度预算';
  @Prop showDetail: boolean = true;

  private getPercent(): number {
    if (this.total <= 0) return 0;
    return Math.min(this.used / this.total, 1);
  }

  private getColor(): string {
    const pct = this.getPercent();
    if (pct >= 1) return COLOR_DANGER;
    return COLOR_PRIMARY;
  }

  private getStatusText(): string {
    const pct = this.getPercent();
    if (pct >= 1) return '已超支';
    if (pct >= 0.8) return '请注意';
    return '预算充足';
  }

  build() {
    Column() {
      if (this.showDetail) {
        Row() {
          Text(this.label)
            .fontSize(FONT_BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(COLOR_TEXT_DARK)
          Blank()
          Text(`${this.used.toFixed(0)} / ${this.total > 0 ? this.total.toFixed(0) : '--'}`)
            .fontSize(FONT_SUBTITLE)
            .fontColor(COLOR_TEXT_SECONDARY)
        }
        .width('100%')
        .margin({ bottom: 10 })
      }

      // 胶囊形进度条
      Row() {
        Stack({ alignContent: Alignment.Start }) {
          // 背景轨道
          Row()
            .width('100%')
            .height('100%')
            .borderRadius(10)
            .backgroundColor(COLOR_DIVIDER)

          // 进度填充
          Row()
            .width(`${Math.min(this.getPercent() * 100, 100)}%`)
            .height('100%')
            .borderRadius(10)
            .backgroundColor(this.getColor())
            .animation({ duration: 600, curve: Curve.EaseOut })
        }
        .width('100%')
        .height(14)
      }
      .width('100%')

      if (this.showDetail) {
        Row() {
          Text(`${(this.getPercent() * 100).toFixed(0)}%`)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getColor())
          Blank()
          Text(this.getStatusText())
            .fontSize(FONT_LABEL)
            .fontColor(this.getColor())
        }
        .width('100%')
        .margin({ top: 10 })
      }
    }
    .width('100%')
  }
}
