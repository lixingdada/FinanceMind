import { router } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';

const PREF_NAME = 'FinanceMindSettings';

@Entry
@Component
struct NotificationPage {
  @State budgetAlertOn: boolean = true;
  @State threshold: number = 80;
  @State overspendAlertOn: boolean = true;
  @State saveMessage: string = '';
  private thresholdOptions: number[] = [50, 60, 70, 80, 90, 100];

  async aboutToAppear(): Promise<void> {
    try {
      const pref = await preferences.getPreferences(getContext(this) as common.UIAbilityContext, PREF_NAME);
      const budgetOn = pref.getSync('budget_alert_on', true) as boolean;
      const thresh = pref.getSync('budget_alert_threshold', 80) as number;
      const overspendOn = pref.getSync('overspend_alert_on', true) as boolean;
      this.budgetAlertOn = budgetOn;
      this.threshold = thresh;
      this.overspendAlertOn = overspendOn;
    } catch (_e) {
      // Use defaults
    }
  }

  async saveSettings(): Promise<void> {
    try {
      const pref = await preferences.getPreferences(getContext(this) as common.UIAbilityContext, PREF_NAME);
      await pref.put('budget_alert_on', this.budgetAlertOn);
      await pref.put('budget_alert_threshold', this.threshold);
      await pref.put('overspend_alert_on', this.overspendAlertOn);
      await pref.flush();

      // Request notification permission if alerts are on
      if (this.budgetAlertOn || this.overspendAlertOn) {
        try {
          await notificationManager.requestEnableNotification();
        } catch (_e) {
          // User may deny, still save settings
        }
      }

      this.saveMessage = '设置已保存';
      setTimeout(() => { this.saveMessage = ''; }, 1500);
    } catch (_e) {
      this.saveMessage = '保存失败';
      setTimeout(() => { this.saveMessage = ''; }, 1500);
    }
  }

  build() {
    Stack() {
      Scroll() {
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
            Text('通知设置')
              .fontSize(18).fontWeight(FontWeight.Bold)
              .layoutWeight(1).textAlign(TextAlign.Center)
            // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
            Row().width(63)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 8 })

          // Budget alert toggle
          Column() {
            Row() {
              Column() {
                Text('预算进度提醒')
                  .fontSize(15).fontColor('#333')
                Text('预算使用达到阈值时推送通知')
                  .fontSize(11).fontColor('#999').margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.budgetAlertOn })
                .onChange((value: boolean) => { this.budgetAlertOn = value; })
            }
            .width('100%')
            .padding({ top: 4, bottom: 4 })

            if (this.budgetAlertOn) {
              Divider().height(0.5).color('#F0F0F0').margin({ top: 8, bottom: 8 })

              Text('提醒阈值：' + this.threshold + '%')
                .fontSize(14).fontColor('#333')
                .width('100%')
                .margin({ bottom: 8 })

              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.thresholdOptions, (value: number) => {
                  Button(value + '%')
                    .fontSize(13).height(32).borderRadius(16)
                    .backgroundColor(this.threshold === value ? '#FF6B6B' : '#F0F0F0')
                    .fontColor(this.threshold === value ? '#FFF' : '#666')
                    .padding({ left: 14, right: 14 })
                    .margin({ right: 6, bottom: 6 })
                    .onClick(() => { this.threshold = value; })
                })
              }
              .width('100%')

              Text('当月度支出达到预算的 ' + this.threshold + '% 时发送通知')
                .fontSize(11).fontColor('#BBB').margin({ top: 6 })
            }
          }
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, top: 12, bottom: 12 })

          // Overspend alert toggle
          Column() {
            Row() {
              Column() {
                Text('超支提醒')
                  .fontSize(15).fontColor('#333')
                Text('当月支出超过预算时立即推送通知')
                  .fontSize(11).fontColor('#999').margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.overspendAlertOn })
                .onChange((value: boolean) => { this.overspendAlertOn = value; })
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          // Notification info
          Column() {
            Text('ℹ️ 关于通知权限')
              .fontSize(14).fontWeight(FontWeight.Bold).fontColor('#333')
              .margin({ bottom: 6 })
            Text('首次开启通知时会请求系统通知权限。请在系统设置中允许 FinanceMind 发送通知，以便及时收到预算提醒。')
              .fontSize(12).fontColor('#999').lineHeight(18)
          }
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 24 })

          // Save button
          Button('保存设置')
            .fontSize(16)
            .width('90%')
            .height(48)
            .borderRadius(24)
            .backgroundColor('#FF6B6B')
            .fontColor('#FFF')
            .onClick(() => { this.saveSettings(); })

          Blank().height(40)
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F6FA')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)

      // Toast
      if (this.saveMessage) {
        Column() {
          Blank()
          Text(this.saveMessage)
            .fontSize(14)
            .fontColor('#FFF')
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .borderRadius(20)
            .backgroundColor('#40000000')
            .margin({ bottom: 80 })
        }
        .width('100%')
        .height('100%')
        .alignItems(HorizontalAlign.Center)
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
  }
}
