import { router } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { EXPENSE_CATEGORIES_TREE, ExpenseCategoryNode, SubCategory, INCOME_CATEGORIES, CategoryItem } from '../model/Category';

const PREF_NAME = 'FinanceMindSettings';

interface CustomCategory {
  name: string;
  icon: string;
  type: number; // 0=expense, 1=income
}

@Entry
@Component
struct CategoryManagePage {
  @State customExpense: CustomCategory[] = [];
  @State customIncome: CustomCategory[] = [];
  @State showAddDialog: boolean = false;
  @State newCatName: string = '';
  @State newCatIcon: string = '';
  @State newCatType: number = 0;
  @State activeTab: number = 0;
  @State saveMessage: string = '';
  @State expandedParents: Set<string> = new Set();
  private defaultIcons: string[] = ['🍜', '🚇', '🛍', '🏠', '💊', '📚', '🎮', '💡', '💰', '🔧', '📈', '🧧', '🧾', '🎯', '🎵', '🐱', '✈', '☕', '💻', '📱'];

  async aboutToAppear(): Promise<void> {
    await this.loadCustomCategories();
  }

  async loadCustomCategories(): Promise<void> {
    try {
      const pref = await preferences.getPreferences(getContext(this) as common.UIAbilityContext, PREF_NAME);
      const expenseStr = pref.getSync('custom_expense_cats', '[]') as string;
      const incomeStr = pref.getSync('custom_income_cats', '[]') as string;
      this.customExpense = JSON.parse(expenseStr) as CustomCategory[];
      this.customIncome = JSON.parse(incomeStr) as CustomCategory[];
    } catch (_e) {
      this.customExpense = [];
      this.customIncome = [];
    }
  }

  async saveCustomCategories(): Promise<void> {
    const pref = await preferences.getPreferences(getContext(this) as common.UIAbilityContext, PREF_NAME);
    await pref.put('custom_expense_cats', JSON.stringify(this.customExpense));
    await pref.put('custom_income_cats', JSON.stringify(this.customIncome));
    await pref.flush();
  }

  toggleExpand(parentName: string): void {
    if (this.expandedParents.has(parentName)) {
      this.expandedParents.delete(parentName);
    } else {
      this.expandedParents.add(parentName);
    }
    // Trigger state update
    this.expandedParents = new Set(this.expandedParents);
  }

  isExpanded(parentName: string): boolean {
    return this.expandedParents.has(parentName);
  }

  addCustomCategory(): void {
    if (!this.newCatName.trim() || !this.newCatIcon.trim()) {
      this.saveMessage = '请填写名称和图标';
      setTimeout(() => { this.saveMessage = ''; }, 1500);
      return;
    }

    const newCat: CustomCategory = {
      name: this.newCatName.trim(),
      icon: this.newCatIcon.trim(),
      type: this.newCatType
    };

    if (this.newCatType === 0) {
      this.customExpense = [...this.customExpense, newCat];
    } else {
      this.customIncome = [...this.customIncome, newCat];
    }

    this.saveCustomCategories();
    this.showAddDialog = false;
    this.newCatName = '';
    this.newCatIcon = '';
    this.saveMessage = '分类已添加';
    setTimeout(() => { this.saveMessage = ''; }, 1500);
  }

  deleteCustomCategory(name: string): void {
    if (this.activeTab === 0) {
      this.customExpense = this.customExpense.filter(c => c.name !== name);
    } else {
      this.customIncome = this.customIncome.filter(c => c.name !== name);
    }
    this.saveCustomCategories();
    this.saveMessage = '分类已删除';
    setTimeout(() => { this.saveMessage = ''; }, 1500);
  }

  build() {
    Stack() {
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
          Text('分类管理')
            .fontSize(18).fontWeight(FontWeight.Bold)
            .layoutWeight(1).textAlign(TextAlign.Center)
          // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
          Row().width(63)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 8 })

        // Tab switch
        Row() {
          Button('支出分类')
            .fontSize(14).height(34).layoutWeight(1).borderRadius(17)
            .backgroundColor(this.activeTab === 0 ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.activeTab === 0 ? '#FFF' : '#666')
            .onClick(() => { this.activeTab = 0; })
          Button('收入分类')
            .fontSize(14).height(34).layoutWeight(1).borderRadius(17)
            .backgroundColor(this.activeTab === 1 ? '#2ED573' : '#F0F0F0')
            .fontColor(this.activeTab === 1 ? '#FFF' : '#666')
            .margin({ left: 8 })
            .onClick(() => { this.activeTab = 1; })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 12 })

        // Category list
        Scroll() {
          Column() {
            if (this.activeTab === 0) {
              // Expense: two-level display
              // Built-in categories with sub-categories
              ForEach(EXPENSE_CATEGORIES_TREE, (parent: ExpenseCategoryNode) => {
                Column() {
                  // Parent row
                  Row() {
                    Text(parent.icon).fontSize(22).margin({ right: 12 })
                    Text(parent.name).fontSize(14).fontColor('#333').fontWeight(FontWeight.Medium).layoutWeight(1)
                    Text('内置')
                      .fontSize(11).fontColor('#CCC')
                      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                      .borderRadius(10).backgroundColor('#F8F8F8')
                      .margin({ right: 8 })
                    Text(this.isExpanded(parent.name) ? '▲' : '▼')
                      .fontSize(12).fontColor('#CCC')
                  }
                  .width('100%')
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  .onClick(() => { this.toggleExpand(parent.name); })

                  // Sub-categories (expanded)
                  if (this.isExpanded(parent.name)) {
                    ForEach(parent.children, (sub: SubCategory) => {
                      Row() {
                        Text('  ')
                          .fontSize(22)
                          .margin({ right: 8 })
                        Text(sub.icon).fontSize(18).margin({ right: 12 })
                        Text(sub.name).fontSize(13).fontColor('#666').layoutWeight(1)
                        Text('子分类')
                          .fontSize(10).fontColor('#DDD')
                          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                          .borderRadius(8).backgroundColor('#FAFAFA')
                      }
                      .width('100%')
                      .padding({ left: 36, right: 16, top: 8, bottom: 8 })
                      .backgroundColor('#FAFAFA')
                      .border({ width: { bottom: 0.5 }, color: '#F5F5F5' })
                    })
                  }

                  Divider().height(0.5).color('#F0F0F0').margin({ left: 16, right: 16 })
                }
                .width('100%')
              })

              // Custom expense categories
              if (this.customExpense.length > 0) {
                Column() {
                  Row() {
                    Text('自定义分类')
                      .fontSize(13).fontColor('#999')
                  }
                  .width('100%')
                  .padding({ left: 16, top: 16, bottom: 8 })

                  ForEach(this.customExpense, (cat: CustomCategory) => {
                    Row() {
                      Text(cat.icon).fontSize(22).margin({ right: 12 })
                      Text(cat.name).fontSize(14).fontColor('#333').layoutWeight(1)
                      Button('删除')
                        .fontSize(11).height(28)
                        .backgroundColor('#FF4757').fontColor('#FFF')
                        .borderRadius(14).padding({ left: 12, right: 12 })
                        .onClick(() => { this.deleteCustomCategory(cat.name); })
                    }
                    .width('100%')
                    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  })
                }
                .width('100%')
                .borderRadius(16)
                .backgroundColor('#FFF')
                .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
                .margin({ left: 16, right: 16, bottom: 16 })
              }
            } else {
              // Income: flat list
              Text('内置分类')
                .fontSize(13).fontColor('#999')
                .width('100%')
                .padding({ left: 20, bottom: 8 })

              Column() {
                ForEach(INCOME_CATEGORIES, (item: CategoryItem) => {
                  Row() {
                    Text(item.icon).fontSize(22).margin({ right: 12 })
                    Text(item.name).fontSize(14).fontColor('#333').layoutWeight(1)
                    Text('内置')
                      .fontSize(11).fontColor('#CCC')
                      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                      .borderRadius(10).backgroundColor('#F8F8F8')
                  }
                  .width('100%')
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  .border({ width: { bottom: 0.5 }, color: '#F0F0F0' })
                })
              }
              .width('100%')
              .borderRadius(16)
              .backgroundColor('#FFF')
              .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
              .margin({ left: 16, right: 16, bottom: 16 })

              // Custom income categories
              if (this.customIncome.length > 0) {
                Column() {
                  Row() {
                    Text('自定义分类')
                      .fontSize(13).fontColor('#999')
                  }
                  .width('100%')
                  .padding({ left: 16, top: 8, bottom: 8 })

                  ForEach(this.customIncome, (cat: CustomCategory) => {
                    Row() {
                      Text(cat.icon).fontSize(22).margin({ right: 12 })
                      Text(cat.name).fontSize(14).fontColor('#333').layoutWeight(1)
                      Button('删除')
                        .fontSize(11).height(28)
                        .backgroundColor('#FF4757').fontColor('#FFF')
                        .borderRadius(14).padding({ left: 12, right: 12 })
                        .onClick(() => { this.deleteCustomCategory(cat.name); })
                    }
                    .width('100%')
                    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  })
                }
                .width('100%')
                .borderRadius(16)
                .backgroundColor('#FFF')
                .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
                .margin({ left: 16, right: 16, bottom: 16 })
              }
            }

            Blank().height(80)
          }
          .width('100%')
        }
        .width('100%')
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)

        // Add button
        Button('+ 添加自定义分类')
          .fontSize(15)
          .width('90%')
          .height(46)
          .borderRadius(23)
          .backgroundColor('#FF6B6B')
          .fontColor('#FFF')
          .margin({ bottom: 16 })
          .onClick(() => {
            this.newCatType = this.activeTab;
            this.showAddDialog = true;
          })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F6FA')

      // Add dialog
      if (this.showAddDialog) {
        Column() {
          Column() {
            Text('添加自定义分类')
              .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#333')
              .margin({ bottom: 16 })

            Row() {
              Text('类型：')
                .fontSize(14).fontColor('#666').margin({ right: 8 })
              Button('支出')
                .fontSize(13).height(28).borderRadius(14)
                .backgroundColor(this.newCatType === 0 ? '#FF6B6B' : '#F0F0F0')
                .fontColor(this.newCatType === 0 ? '#FFF' : '#666')
                .onClick(() => { this.newCatType = 0; })
              Button('收入')
                .fontSize(13).height(28).borderRadius(14)
                .backgroundColor(this.newCatType === 1 ? '#2ED573' : '#F0F0F0')
                .fontColor(this.newCatType === 1 ? '#FFF' : '#666')
                .margin({ left: 6 })
                .onClick(() => { this.newCatType = 1; })
            }
            .width('100%')
            .margin({ bottom: 12 })

            TextInput({ placeholder: '分类名称', text: this.newCatName })
              .fontSize(14).height(40)
              .backgroundColor('#F8F8F8').borderRadius(8)
              .width('100%')
              .onChange((value: string) => { this.newCatName = value; })
              .margin({ bottom: 10 })

            Text('选择图标')
              .fontSize(12).fontColor('#999')
              .width('100%')
              .margin({ bottom: 6 })

            Grid() {
              ForEach(this.defaultIcons, (icon: string) => {
                GridItem() {
                  Text(icon)
                    .fontSize(24)
                    .width(44).height(44)
                    .borderRadius(8)
                    .backgroundColor(this.newCatIcon === icon ? '#FF6B6B20' : '#F8F8F8')
                    .border({ width: this.newCatIcon === icon ? 2 : 0, color: '#FF6B6B' })
                    .textAlign(TextAlign.Center)
                    .onClick(() => { this.newCatIcon = icon; })
                }
              })
            }
            .columnsTemplate('1fr 1fr 1fr 1fr 1fr')
            .rowsGap(6)
            .columnsGap(6)
            .height(200)
            .margin({ bottom: 16 })

            Row() {
              Button('取消')
                .fontSize(14).height(40).layoutWeight(1).borderRadius(20)
                .backgroundColor('#F0F0F0').fontColor('#666')
                .onClick(() => { this.showAddDialog = false; })
              Button('确定添加')
                .fontSize(14).height(40).layoutWeight(1).borderRadius(20)
                .backgroundColor('#FF6B6B').fontColor('#FFF')
                .margin({ left: 10 })
                .onClick(() => { this.addCustomCategory(); })
            }
            .width('100%')
          }
          .width('85%')
          .padding(20)
          .borderRadius(16)
          .backgroundColor('#FFF')
          .shadow({ radius: 16, color: '#20000000', offsetY: 8 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#60000000')
        .onClick(() => { this.showAddDialog = false; })
      }

      // Toast
      if (this.saveMessage) {
        Column() {
          Blank()
          Text(this.saveMessage)
            .fontSize(14).fontColor('#FFF')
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
