import { BudgetManager } from '../manager/BudgetManager';
import { EXPENSE_CATEGORIES, CategoryItem } from '../model/Category';
import { saveApiKey, getStoredApiKey } from '../service/AIService';
import { preferences } from '@kit.ArkData';
import { SecurityManager } from '../manager/SecurityManager';

@Component
export struct MineContent {
  @State totalBudget: string = '';
  @State categoryBudgets: Record<string, string> = {};
  @State yearMonth: string = '';
  @State saveMessage: string = '';
  @State apiKey: string = '';
  @State showApiKey: boolean = false;
  @State biometricLockOn: boolean = false;
  @State biometricAvailable: boolean = false;
  onNavigateToExport?: () => void;
  onNavigateToNotification?: () => void;
  onNavigateToCategory?: () => void;
  onNavigateToAbout?: () => void;
  private budgetManager: BudgetManager = new BudgetManager(getContext(this));
  private securityManager: SecurityManager = new SecurityManager(getContext(this));

  aboutToAppear(): void {
    const now = new Date();
    this.yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    this.loadBudgets();
  }

  async loadBudgets(): Promise<void> {
    const total = await this.budgetManager.getTotalBudget(this.yearMonth);
    this.totalBudget = total > 0 ? total.toString() : '';

    const budgets = await this.budgetManager.getMonthBudgets(this.yearMonth);
    const record: Record<string, string> = {};
    for (const b of budgets) {
      if (b.category !== 'total') {
        record[b.category] = b.amount.toString();
      }
    }
    this.categoryBudgets = record;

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
    this.showSaveSuccess();
  }

  async saveCategoryBudget(category: string): Promise<void> {
    const value = this.categoryBudgets[category];
    if (!value || value === '') return;
    const amount = parseFloat(value);
    if (isNaN(amount) || amount <= 0) return;

    await this.budgetManager.setBudget({
      id: 0,
      category: category,
      amount: amount,
      month: this.yearMonth
    });
    this.showSaveSuccess();
  }

  showSaveSuccess(): void {
    this.saveMessage = '保存成功';
    setTimeout(() => { this.saveMessage = ''; }, 1500);
  }

  build() {
    Stack() {
      Scroll() {
        Column() {
          // Title
          Text('我的')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333')
            .width('100%')
            .padding({ left: 20, top: 24, bottom: 12 })

          // Total budget card
          Column() {
            Text('月度总预算')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
              .width('100%')
              .margin({ bottom: 12 })

            Row() {
              Text('¥')
                .fontSize(20)
                .fontColor('#999')
                .margin({ right: 4 })
              TextInput({ placeholder: '设置月度预算', text: this.totalBudget })
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333')
                .type(InputType.Number)
                .backgroundColor('#F8F8F8')
                .borderRadius(8)
                .height(48)
                .layoutWeight(1)
                .onChange((value: string) => { this.totalBudget = value; })
              Button('保存')
                .fontSize(13)
                .height(36)
                .borderRadius(18)
                .backgroundColor('#FF6B6B')
                .fontColor('#FFF')
                .padding({ left: 16, right: 16 })
                .margin({ left: 10 })
                .onClick(() => { this.saveTotalBudget(); })
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          // Category budgets
          Column() {
            Text('分类预算')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
              .width('100%')
              .margin({ bottom: 12 })

            ForEach(EXPENSE_CATEGORIES, (cat: CategoryItem) => {
              Row() {
                Text(cat.icon)
                  .fontSize(20)
                  .margin({ right: 10 })
                Text(cat.name)
                  .fontSize(14)
                  .fontColor('#333')
                  .width(50)
                TextInput({ placeholder: '不限', text: this.categoryBudgets[cat.name] ?? '' })
                  .fontSize(14)
                  .height(36)
                  .type(InputType.Number)
                  .backgroundColor('#F8F8F8')
                  .borderRadius(8)
                  .layoutWeight(1)
                  .onChange((value: string) => {
                    this.categoryBudgets[cat.name] = value;
                  })
                Button('设')
                  .fontSize(12)
                  .height(30)
                  .borderRadius(15)
                  .backgroundColor('#F0F0F0')
                  .fontColor('#666')
                  .padding({ left: 12, right: 12 })
                  .margin({ left: 8 })
                  .onClick(() => { this.saveCategoryBudget(cat.name); })
              }
              .width('100%')
              .padding({ top: 8, bottom: 8 })
              .border({ width: { bottom: 0.5 }, color: '#F0F0F0' })
            })
          }
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          // Menu items
          Column() {
            // API Key setting
            Row() {
              Text('🔑')
                .fontSize(20)
                .margin({ right: 12 })
              Column() {
                Text('DeepSeek API Key')
                  .fontSize(14)
                  .fontColor('#333')
                Text(this.apiKey ? '已配置 (点击修改)' : '未配置 (点击设置)')
                  .fontSize(11)
                  .fontColor(this.apiKey ? '#2ED573' : '#FF6B6B')
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text('>')
                .fontSize(16)
                .fontColor('#CCC')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => { this.showApiKey = !this.showApiKey; })

            // Expandable API Key input
            if (this.showApiKey) {
              Row() {
                TextInput({ placeholder: '输入 DeepSeek API Key...', text: this.apiKey })
                  .fontSize(13)
                  .height(40)
                  .backgroundColor('#F8F8F8')
                  .borderRadius(8)
                  .layoutWeight(1)
                  .onChange((value: string) => { this.apiKey = value; })
                Button('保存')
                  .fontSize(13)
                  .height(36)
                  .borderRadius(18)
                  .backgroundColor('#FF6B6B')
                  .fontColor('#FFF')
                  .padding({ left: 16, right: 16 })
                  .margin({ left: 8 })
                  .onClick(async () => {
                    await saveApiKey(getContext(this), this.apiKey);
                    this.saveMessage = 'API Key 已保存';
                    this.showApiKey = false;
                    setTimeout(() => { this.saveMessage = ''; }, 1500);
                  })
              }
              .width('100%')
              .padding({ left: 16, right: 16, bottom: 12 })
            }

            Divider().height(0.5).color('#F0F0F0').margin({ left: 16, right: 16 })

            Row() {
              Text('📊').fontSize(20).margin({ right: 12 })
              Column() {
                Text('数据导出').fontSize(14).fontColor('#333')
                Text('导出CSV格式账单数据').fontSize(11).fontColor('#BBB').margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start).layoutWeight(1)
              Text('>').fontSize(16).fontColor('#CCC')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => {
              if (this.onNavigateToExport) { this.onNavigateToExport(); }
            })

            Divider().height(0.5).color('#F0F0F0').margin({ left: 16, right: 16 })

            Row() {
              Text('🔔').fontSize(20).margin({ right: 12 })
              Column() {
                Text('通知设置').fontSize(14).fontColor('#333')
                Text('超预算提醒').fontSize(11).fontColor('#BBB').margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start).layoutWeight(1)
              Text('>').fontSize(16).fontColor('#CCC')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => {
              if (this.onNavigateToNotification) { this.onNavigateToNotification(); }
            })

            Divider().height(0.5).color('#F0F0F0').margin({ left: 16, right: 16 })

            Row() {
              Text('📋').fontSize(20).margin({ right: 12 })
              Column() {
                Text('分类管理').fontSize(14).fontColor('#333')
                Text('自定义收支分类').fontSize(11).fontColor('#BBB').margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start).layoutWeight(1)
              Text('>').fontSize(16).fontColor('#CCC')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => {
              if (this.onNavigateToCategory) { this.onNavigateToCategory(); }
            })

            if (this.biometricAvailable) {
              Divider().height(0.5).color('#F0F0F0').margin({ left: 16, right: 16 })

              Row() {
                Text('🔒').fontSize(20).margin({ right: 12 })
                Column() {
                  Text('生物识别锁').fontSize(14).fontColor('#333')
                  Text('应用切换前台时需验证身份').fontSize(11).fontColor('#BBB').margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start).layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.biometricLockOn })
                  .onChange(async (value: boolean) => {
                    this.biometricLockOn = value;
                    const pref = await preferences.getPreferences(getContext(this), 'FinanceMindSettings');
                    await pref.put('biometric_lock_on', value);
                    await pref.flush();
                  })
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            }

            Divider().height(0.5).color('#F0F0F0').margin({ left: 16, right: 16 })

            Row() {
              Text('ℹ️').fontSize(20).margin({ right: 12 })
              Column() {
                Text('关于').fontSize(14).fontColor('#333')
                Text('FinanceMind v1.0.0').fontSize(11).fontColor('#BBB').margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start).layoutWeight(1)
              Text('>').fontSize(16).fontColor('#CCC')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => {
              if (this.onNavigateToAbout) { this.onNavigateToAbout(); }
            })
          }
          .width('100%')
          .padding({ top: 4, bottom: 4 })
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
          .margin({ left: 16, right: 16, bottom: 12 })

          Blank().height(40)
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F6FA')
      .scrollBar(BarState.Off)
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])

      // Save toast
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
