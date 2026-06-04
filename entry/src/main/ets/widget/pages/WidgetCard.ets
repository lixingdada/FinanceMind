@Entry
@Component
struct WidgetCard {
  @LocalStorageProp('balance') balance: string = '0.00';
  @LocalStorageProp('todayExpense') todayExpense: string = '0.00';
  @LocalStorageProp('budgetPercent') budgetPercent: number = 0;
  @LocalStorageProp('budgetColor') budgetColor: string = '#2ED573';
  @LocalStorageProp('recent1') recent1: string = '';
  @LocalStorageProp('recent2') recent2: string = '';
  @LocalStorageProp('recent3') recent3: string = '';
  @LocalStorageProp('formDimension') formDimension: number = 2;

  build() {
    if (this.formDimension === 2) {
      // Small 2x2 widget
      Column() {
        Text('本月结余')
          .fontSize(11)
          .fontColor('#999')
          .margin({ bottom: 2 })

        Text('¥' + this.balance)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333')
          .margin({ bottom: 6 })

        Row() {
          Text('今日支出')
            .fontSize(10)
            .fontColor('#999')
          Text('¥' + this.todayExpense)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF6B6B')
            .margin({ left: 4 })
        }
      }
      .width('100%')
      .height('100%')
      .padding(12)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Start)
      .backgroundColor('#FFF')
      .borderRadius(12)
    } else {
      // Medium 2x4 widget
      Column() {
        Row() {
          Column() {
            Text('本月结余')
              .fontSize(11)
              .fontColor('#999')
            Text('¥' + this.balance)
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Column() {
            Text('预算进度')
              .fontSize(10)
              .fontColor('#999')
            Text(this.budgetPercent.toFixed(0) + '%')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.budgetColor)
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('100%')
        .margin({ bottom: 8 })

        // Budget bar
        Stack({ alignContent: Alignment.Start }) {
          Row()
            .width('100%')
            .height(4)
            .borderRadius(2)
            .backgroundColor('#F0F0F0')
          Row()
            .width(this.budgetPercent.toFixed(0) + '%')
            .height(4)
            .borderRadius(2)
            .backgroundColor(this.budgetColor)
        }
        .width('100%')
        .margin({ bottom: 8 })

        // Recent 3 bills
        if (this.recent1) {
          Text(this.recent1)
            .fontSize(10)
            .fontColor('#666')
            .maxLines(1)
            .width('100%')
        }
        if (this.recent2) {
          Text(this.recent2)
            .fontSize(10)
            .fontColor('#666')
            .maxLines(1)
            .width('100%')
            .margin({ top: 2 })
        }
        if (this.recent3) {
          Text(this.recent3)
            .fontSize(10)
            .fontColor('#666')
            .maxLines(1)
            .width('100%')
            .margin({ top: 2 })
        }
      }
      .width('100%')
      .height('100%')
      .padding(14)
      .backgroundColor('#FFF')
      .borderRadius(12)
    }
  }
}
