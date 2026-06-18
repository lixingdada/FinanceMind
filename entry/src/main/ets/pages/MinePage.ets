import { BudgetManager } from '../manager/BudgetManager';
import { saveApiKey, getStoredApiKey } from '../service/AIService';
import { preferences } from '@kit.ArkData';
import { SecurityManager } from '../manager/SecurityManager';
import {
  COLOR_PRIMARY, COLOR_PRIMARY_LIGHT, COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_BODY, COLOR_TEXT_PLACEHOLDER, COLOR_TEXT_MUTED,
  COLOR_DIVIDER, COLOR_FILTER_BG, COLOR_INCOME_ALT, COLOR_INPUT_BG, COLOR_TOAST_BG,
  SPACING_PAGE_HORIZONTAL, SPACING_CARD_PADDING,
  SPACING_CARD_MARGIN_BOTTOM, RADIUS_CARD, RADIUS_BUTTON, RADIUS_TAG,
  FONT_BODY, FONT_SUBTITLE, FONT_LABEL,
  ICON_SMALL, LIST_ITEM_HEIGHT
} from '../common/Theme';

@Component
export struct MineContent {
  @State totalBudget: string = '';
  @State yearMonth: string = '';
  @State saveMessage: string = '';
  @State apiKey: string = '';
  @State showApiKey: boolean = false;
  @State biometricLockOn: boolean = false;
  @State biometricAvailable: boolean = false;
  onNavigateToExport?: () => void;
  onNavigateToNotification?: () => void;
  onNavigateToAbout?: () => void;
  private budgetManager: BudgetManager = new BudgetManager(getContext(this));
  private securityManager: SecurityManager = new SecurityManager(getContext(this));

  aboutToAppear(): void {
    const now = new Date();
    this.yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    this.loadData();
  }

  onPageShow(): void {
    this.loadData();
  }

  async loadData(): Promise<void> {
    const total = await this.budgetManager.getTotalBudget(this.yearMonth);
    this.totalBudget = total > 0 ? total.toString() : '';

    const key = await getStoredApiKey(getContext(this));
    this.apiKey = key;

    // Load biometric settings
    try {
      const pref = await preferences.getPreferences(getContext(this), 'FinanceMindSettings');
      this.biometricLockOn = pref.getSync('biometric_lock_on', false) as boolean;
      this.biometricAvailable = this.securityManager.isBiometricAvailable();
    } catch (_e) {
      this.biometricLockOn = false;
    }
  }

  async saveTotalBudget(): Promise<void> {
    const amount = parseFloat(this.totalBudget);
    if (isNaN(amount) || amount <= 0) {
      this.totalBudget = '';
      return;
    }
    await this.budgetManager.setTotalBudget(this.yearMonth, amount);
    AppStorage.set<number>('billRefreshKey', Date.now());
    this.showSaveSuccess();
  }

  showSaveSuccess(): void {
    this.saveMessage = '保存成功';
    setTimeout(() => { this.saveMessage = ''; }, 1500);
  }

  build() {
    Stack() {
      Column() {
        Scroll() {
          Column() {
            // ===== 月度预算 =====
            Column() {
              Text('月度预算设置')
                .fontSize(FONT_BODY)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_DARK)
                .width('100%')
                .margin({ bottom: 12 })

              Row() {
                Text('¥')
                  .fontSize(FONT_BODY)
                  .fontColor(COLOR_TEXT_SECONDARY)
                  .margin({ right: 8 })
                TextInput({ placeholder: '设置月度预算', text: this.totalBudget })
                  .fontSize(FONT_BODY)
                  .fontColor(COLOR_TEXT_DARK)
                  .type(InputType.Number)
                  .backgroundColor(COLOR_FILTER_BG)
                  .borderRadius(RADIUS_BUTTON)
                  .padding({ left: 16, right: 16 })
                  .height(44)
                  .layoutWeight(1)
                  .onChange((value: string) => { this.totalBudget = value; })
                Button('保存')
                  .fontSize(FONT_SUBTITLE)
                  .height(44)
                  .borderRadius(RADIUS_BUTTON)
                  .backgroundColor(COLOR_PRIMARY)
                  .fontColor('#FFF')
                  .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
                  .margin({ left: 10 })
                  .onClick(() => { this.saveTotalBudget(); })
              }
              .width('100%')
            }
            .width('100%')
            .padding(SPACING_CARD_PADDING)
            .borderRadius(RADIUS_CARD)
            .backgroundColor(COLOR_CARD_BG)
            .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: SPACING_CARD_PADDING })

            // ===== 功能列表 =====
            Column() {
              // API Key 设置
              Column() {
                Row() {
                  Text('🔑')
                    .fontSize(18)
                    .width(ICON_SMALL)
                    .height(ICON_SMALL)
                    .borderRadius(ICON_SMALL / 2)
                    .backgroundColor(COLOR_PRIMARY_LIGHT)
                    .textAlign(TextAlign.Center)
                    .margin({ right: 12 })

                  Column() {
                    Text('智谱 GLM API Key')
                      .fontSize(FONT_BODY)
                      .fontColor(COLOR_TEXT_DARK)
                    Text(this.apiKey ? '已配置' : '未配置（GLM-4-Flash 免费）')
                      .fontSize(FONT_LABEL)
                      .fontColor(this.apiKey ? COLOR_INCOME_ALT : COLOR_PRIMARY)
                      .margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text('›')
                    .fontSize(20)
                    .fontColor(COLOR_TEXT_PLACEHOLDER)
                }
                .width('100%')
                .height(LIST_ITEM_HEIGHT)
                .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
                .onClick(() => { this.showApiKey = !this.showApiKey; })

                if (this.showApiKey) {
                  Row() {
                    TextInput({ placeholder: '输入智谱 API Key...', text: this.apiKey })
                      .fontSize(FONT_SUBTITLE)
                      .height(40)
                      .backgroundColor(COLOR_INPUT_BG)
                      .borderRadius(8)
                      .layoutWeight(1)
                      .onChange((value: string) => { this.apiKey = value; })
                    Button('保存')
                      .fontSize(FONT_SUBTITLE)
                      .height(36)
                      .borderRadius(RADIUS_BUTTON)
                      .backgroundColor(COLOR_PRIMARY)
                      .fontColor('#FFF')
                      .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
                      .margin({ left: 8 })
                      .onClick(async () => {
                        await saveApiKey(getContext(this), this.apiKey);
                        this.saveMessage = 'API Key 已保存';
                        this.showApiKey = false;
                        setTimeout(() => { this.saveMessage = ''; }, 1500);
                      })
                  }
                  .width('100%')
                  .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING, bottom: 12 })
                }
              }
              .width('100%')

              Divider().height(0.5).color(COLOR_DIVIDER).margin({ left: 64, right: SPACING_CARD_PADDING })

              // 数据导出
              Row() {
                Text('📊')
                  .fontSize(18)
                  .width(36)
                  .height(36)
                  .borderRadius(18)
                  .backgroundColor('#1AFF6B6B')
                  .textAlign(TextAlign.Center)
                  .margin({ right: 12 })

                Column() {
                  Text('数据导出')
                    .fontSize(FONT_BODY)
                    .fontColor(COLOR_TEXT_DARK)
                  Text('导出CSV格式账单数据')
                    .fontSize(FONT_LABEL)
                    .fontColor(COLOR_TEXT_MUTED)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text('›')
                  .fontSize(20)
                  .fontColor(COLOR_TEXT_PLACEHOLDER)
              }
              .width('100%')
              .height(LIST_ITEM_HEIGHT)
              .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
              .onClick(() => {
                if (this.onNavigateToExport) { this.onNavigateToExport(); }
              })

              Divider().height(0.5).color(COLOR_DIVIDER).margin({ left: 64, right: SPACING_CARD_PADDING })

              // 通知设置
              Row() {
                Text('🔔')
                  .fontSize(18)
                  .width(ICON_SMALL)
                  .height(ICON_SMALL)
                  .borderRadius(ICON_SMALL / 2)
                  .backgroundColor(COLOR_PRIMARY_LIGHT)
                  .textAlign(TextAlign.Center)
                  .margin({ right: 12 })

                Column() {
                  Text('通知设置')
                    .fontSize(FONT_BODY)
                    .fontColor(COLOR_TEXT_DARK)
                  Text('超预算提醒')
                    .fontSize(FONT_LABEL)
                    .fontColor(COLOR_TEXT_MUTED)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text('›')
                  .fontSize(20)
                  .fontColor(COLOR_TEXT_PLACEHOLDER)
              }
              .width('100%')
              .height(LIST_ITEM_HEIGHT)
              .padding({ left: 16, right: 16 })
              .onClick(() => {
                if (this.onNavigateToNotification) { this.onNavigateToNotification(); }
              })

              // 生物识别锁（仅可用时显示）
              if (this.biometricAvailable) {
                Divider().height(0.5).color(COLOR_DIVIDER).margin({ left: 64, right: SPACING_CARD_PADDING })

                Row() {
                  Text('🔒')
                    .fontSize(18)
                    .width(ICON_SMALL)
                    .height(ICON_SMALL)
                    .borderRadius(ICON_SMALL / 2)
                    .backgroundColor(COLOR_PRIMARY_LIGHT)
                    .textAlign(TextAlign.Center)
                    .margin({ right: 12 })

                  Column() {
                    Text('生物识别锁')
                      .fontSize(FONT_BODY)
                      .fontColor(COLOR_TEXT_DARK)
                    Text('应用切换前台时需验证身份')
                      .fontSize(FONT_LABEL)
                      .fontColor(COLOR_TEXT_MUTED)
                      .margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Toggle({ type: ToggleType.Switch, isOn: this.biometricLockOn })
                    .onChange(async (value: boolean) => {
                      this.biometricLockOn = value;
                      const pref = await preferences.getPreferences(getContext(this), 'FinanceMindSettings');
                      await pref.put('biometric_lock_on', value);
                      await pref.flush();
                    })
                }
                .width('100%')
                .height(LIST_ITEM_HEIGHT)
                .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
              }

              Divider().height(0.5).color(COLOR_DIVIDER).margin({ left: 64, right: SPACING_CARD_PADDING })

              // 关于
              Row() {
                Text('ℹ️')
                  .fontSize(18)
                  .width(ICON_SMALL)
                  .height(ICON_SMALL)
                  .borderRadius(ICON_SMALL / 2)
                  .backgroundColor(COLOR_PRIMARY_LIGHT)
                  .textAlign(TextAlign.Center)
                  .margin({ right: 12 })

                Column() {
                  Text('关于')
                    .fontSize(FONT_BODY)
                    .fontColor(COLOR_TEXT_DARK)
                  Text('FinanceMind v1.0.0')
                    .fontSize(FONT_LABEL)
                    .fontColor(COLOR_TEXT_MUTED)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text('›')
                  .fontSize(20)
                  .fontColor(COLOR_TEXT_PLACEHOLDER)
              }
              .width('100%')
              .height(LIST_ITEM_HEIGHT)
              .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
              .onClick(() => {
                if (this.onNavigateToAbout) { this.onNavigateToAbout(); }
              })
            }
            .width('100%')
            .padding({ top: 4, bottom: 4 })
            .borderRadius(RADIUS_CARD)
            .backgroundColor(COLOR_CARD_BG)
            .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL })
          }
          .width('100%')
          .padding({ top: SPACING_CARD_PADDING })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        // 版本号 — 页面底部
        Text('FinanceMind v1.0.0')
          .fontSize(FONT_LABEL)
          .fontColor(COLOR_TEXT_MUTED)
          .textAlign(TextAlign.Center)
          .width('100%')
          .margin({ bottom: 16 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(COLOR_BG)

      // Toast
      if (this.saveMessage) {
        Column() {
          Blank()
          Text(this.saveMessage)
            .fontSize(FONT_BODY)
            .fontColor('#FFF')
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .borderRadius(RADIUS_TAG)
            .backgroundColor(COLOR_TOAST_BG)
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
