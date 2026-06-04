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
    if (pct >= 1) return '#FF4757';
    if (pct >= 0.8) return '#FFA502';
    return '#2ED573';
  }

  build() {
    Column() {
      if (this.showDetail) {
        Row() {
          Text(this.label)
            .fontSize(13)
            .fontColor('#666')
          Blank()
          Text(`${this.used.toFixed(0)} / ${this.total.toFixed(0)}`)
            .fontSize(13)
            .fontColor('#999')
        }
        .width('100%')
        .margin({ bottom: 8 })
      }

      Stack({ alignContent: Alignment.Start }) {
        // Background track
        Row()
          .width('100%')
          .height(8)
          .borderRadius(4)
          .backgroundColor('#F0F0F0')

        // Progress fill
        Row()
          .width(`${Math.min(this.getPercent() * 100, 100)}%`)
          .height(8)
          .borderRadius(4)
          .backgroundColor(this.getColor())
          .animation({ duration: 600, curve: Curve.EaseOut })
      }
      .width('100%')

      if (this.showDetail) {
        Row() {
          Text(`${(this.getPercent() * 100).toFixed(0)}%`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getColor())
          Blank()
          Text(this.getPercent() >= 1 ? '已超支' :
            this.getPercent() >= 0.8 ? '请注意' : '预算充足')
            .fontSize(12)
            .fontColor(this.getColor())
        }
        .width('100%')
        .margin({ top: 8 })
      }
    }
    .width('100%')
  }
}
