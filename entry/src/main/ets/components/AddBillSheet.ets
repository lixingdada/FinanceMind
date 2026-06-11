import { EXPENSE_CATEGORIES_TREE, ExpenseCategoryNode, SubCategory, INCOME_CATEGORIES, CategoryItem } from '../model/Category';
import { Bill, BillType } from '../model/Bill';
import { BillManager } from '../manager/BillManager';
import { suggestCategory, CategorySuggestion } from '../service/AIService';
import { preferences } from '@kit.ArkData';
import {
  COLOR_PRIMARY, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY, COLOR_TEXT_BODY,
  COLOR_DIVIDER, COLOR_FILTER_BG, COLOR_INCOME, COLOR_INPUT_BG, COLOR_DRAG_HANDLE,
  SPACING_PAGE_HORIZONTAL, SPACING_CARD_PADDING, RADIUS_CARD, RADIUS_TAG, RADIUS_BUTTON,
  FONT_BODY, FONT_SUBTITLE, FONT_LABEL
} from '../common/Theme';

interface CorrectionRecord {
  input: string;
  ai: string;
  user: string;
}

@CustomDialog
export struct AddBillSheet {
  controller: CustomDialogController;
  onComplete?: () => void;
  @State billType: number = 0;
  @State selectedParentCategory: string = '餐饮';
  @State selectedSubCategory: string = '午餐';
  @State amount: string = '';
  @State remark: string = '';
  @State date: string = '';
  @State subCategories: SubCategory[] = [];
  @State expenseParentNames: string[] = [];
  @State incomeCategoryNames: string[] = [];
  @State aiSuggestedCategory: string = '';
  @State showAISuggestion: boolean = false;
  private suggestionTimer: number | null = null;
  private billManager: BillManager = new BillManager(getContext(this));

  aboutToAppear(): void {
    this.expenseParentNames = EXPENSE_CATEGORIES_TREE.map((c: ExpenseCategoryNode) => c.name);
    this.incomeCategoryNames = INCOME_CATEGORIES.map((c: CategoryItem) => c.name);
    this.updateSubCategories();
    const now = new Date();
    this.date = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  }

  updateSubCategories(): void {
    if (this.billType === BillType.EXPENSE) {
      const found: ExpenseCategoryNode | undefined = EXPENSE_CATEGORIES_TREE.find((c: ExpenseCategoryNode) => c.name === this.selectedParentCategory);
      if (found !== undefined) {
        this.subCategories = found.children;
      } else {
        this.subCategories = [];
      }
      if (this.subCategories.length > 0) {
        this.selectedSubCategory = this.subCategories[0].name;
      }
    } else {
      this.selectedSubCategory = this.selectedParentCategory;
    }
  }

  onExpenseParentSelected(parentName: string): void {
    this.selectedParentCategory = parentName;
    const found: ExpenseCategoryNode | undefined = EXPENSE_CATEGORIES_TREE.find((c: ExpenseCategoryNode) => c.name === parentName);
    if (found !== undefined) {
      this.subCategories = found.children;
    } else {
      this.subCategories = [];
    }
    if (this.subCategories.length > 0) {
      this.selectedSubCategory = this.subCategories[0].name;
    }
  }

  onTypeChange(type: number): void {
    this.billType = type;
    this.showAISuggestion = false;
    this.aiSuggestedCategory = '';
    if (type === BillType.EXPENSE) {
      this.selectedParentCategory = '餐饮';
      this.updateSubCategories();
    } else {
      this.selectedParentCategory = INCOME_CATEGORIES[0].name;
      this.subCategories = [];
      this.selectedSubCategory = this.selectedParentCategory;
    }
  }

  triggerAISuggestion(): void {
    if (this.suggestionTimer !== null) {
      clearTimeout(this.suggestionTimer);
    }
    this.showAISuggestion = false;

    const remark: string = this.remark.trim();
    if (!remark || remark.length < 2) {
      return;
    }

    this.suggestionTimer = setTimeout(() => {
      suggestCategory(getContext(this), this.remark, this.billType).then((suggestion: CategorySuggestion | null) => {
        if (suggestion !== null && suggestion.category) {
          this.aiSuggestedCategory = suggestion.category;
          this.showAISuggestion = true;
        }
      });
    }, 800);
  }

  async recordCorrection(): Promise<void> {
    if (!this.aiSuggestedCategory || !this.showAISuggestion) return;
    const userCategory = this.getSelectedCategory();
    if (userCategory === this.aiSuggestedCategory) return;
    try {
      const pref = await preferences.getPreferences(getContext(this), 'FinanceMindSettings');
      const existingStr: string = pref.getSync('ai_corrections_log', '[]') as string;
      const corrections: CorrectionRecord[] = JSON.parse(existingStr) as CorrectionRecord[];
      const record: CorrectionRecord = {
        input: this.remark,
        ai: this.aiSuggestedCategory,
        user: userCategory
      };
      corrections.push(record);
      const trimmed = corrections.slice(-50);
      await pref.put('ai_corrections_log', JSON.stringify(trimmed));
      await pref.flush();
    } catch (_e) {
      // Silently fail
    }
  }

  onKeyPress(key: string): void {
    if (key === '⌫') {
      this.amount = this.amount.slice(0, -1);
    } else if (key === '完成') {
      this.onSave();
    } else if (key === '.') {
      if (!this.amount.includes('.') && this.amount.length > 0) {
        this.amount += '.';
      }
    } else {
      if (this.amount.includes('.')) {
        const parts: string[] = this.amount.split('.');
        if (parts[1].length >= 2) {
          return;
        }
      }
      if (this.amount === '0' && key !== '.') {
        this.amount = key;
      } else {
        this.amount += key;
      }
    }
  }

  getSelectedCategory(): string {
    if (this.billType === BillType.EXPENSE) {
      return this.selectedSubCategory || this.selectedParentCategory;
    } else {
      return this.selectedParentCategory;
    }
  }

  async onSave(): Promise<void> {
    const amt: number = parseFloat(this.amount);
    if (isNaN(amt) || amt <= 0) {
      return;
    }

    const bill: Bill = {
      id: 0,
      type: this.billType,
      amount: amt,
      category: this.getSelectedCategory(),
      remark: this.remark,
      date: this.date,
      createTime: Date.now()
    };

    try {
      await this.billManager.addBill(bill);
      await this.recordCorrection();
      this.controller.close();
      if (this.onComplete) {
        this.onComplete();
      }
    } catch (_e) {
      // handle error
    }
  }

  build() {
    Column() {
      // 顶部拖拽条
      Row()
        .width(36)
        .height(4)
        .borderRadius(2)
        .backgroundColor(COLOR_DRAG_HANDLE)
        .margin({ top: 8, bottom: 8 })

      // 支出/收入 胶囊形Tab
      Row() {
        Row() {
          Button('支出')
            .fontSize(FONT_BODY)
            .height(34)
            .padding({ left: 28, right: 28 })
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.billType === BillType.EXPENSE ? COLOR_PRIMARY : COLOR_FILTER_BG)
            .fontColor(this.billType === BillType.EXPENSE ? '#FFF' : COLOR_TEXT_SECONDARY)
            .onClick(() => this.onTypeChange(BillType.EXPENSE))
          Button('收入')
            .fontSize(FONT_BODY)
            .height(34)
            .padding({ left: 28, right: 28 })
            .borderRadius(RADIUS_TAG)
            .backgroundColor(this.billType === BillType.INCOME ? COLOR_INCOME : COLOR_FILTER_BG)
            .fontColor(this.billType === BillType.INCOME ? '#FFF' : COLOR_TEXT_SECONDARY)
            .margin({ left: 8 })
            .onClick(() => this.onTypeChange(BillType.INCOME))
        }
        .padding(4)
        .borderRadius(RADIUS_TAG)
        .backgroundColor(COLOR_FILTER_BG)

        Blank()

        Button() {
          Text('×')
            .fontSize(24)
            .fontWeight(FontWeight.Lighter)
            .fontColor(COLOR_TEXT_SECONDARY)
        }
        .backgroundColor(Color.Transparent)
        .width(36)
        .height(36)
        .onClick(() => { this.controller.close(); })
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 4, bottom: 12 })

      // 中间分类区域 — 可滚动
      Scroll() {
        Column() {
          if (this.billType === BillType.EXPENSE) {
            // 支出：父分类横向滚动
            Row() {
              ForEach(this.expenseParentNames, (name: string) => {
                Button(name)
                  .fontSize(FONT_SUBTITLE)
                  .height(32)
                  .borderRadius(RADIUS_TAG)
                  .backgroundColor(this.selectedParentCategory === name ? COLOR_PRIMARY : COLOR_FILTER_BG)
                  .fontColor(this.selectedParentCategory === name ? '#FFF' : COLOR_TEXT_SECONDARY)
                  .padding({ left: SPACING_CARD_PADDING, right: SPACING_CARD_PADDING })
                  .margin({ right: 8 })
                  .onClick(() => { this.onExpenseParentSelected(name); })
              })
            }
            .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL })
            .width('100%')

            // AI建议
            if (this.showAISuggestion) {
              Row() {
                Text('💡 AI推荐: ' + this.aiSuggestedCategory)
                  .fontSize(FONT_LABEL)
                  .fontColor(COLOR_PRIMARY)
                  .padding({ left: 4 })
              }
              .width('100%')
              .padding({ left: SPACING_PAGE_HORIZONTAL, top: 6, bottom: 4 })
            }

            // 子分类宫格
            if (this.subCategories.length > 0) {
              Grid() {
                ForEach(this.subCategories, (sub: SubCategory) => {
                  GridItem() {
                    Column() {
                      Column() {
                        Text(sub.icon)
                          .fontSize(28)
                      }
                      .width(64)
                      .height(64)
                      .borderRadius(RADIUS_CARD)
                      .backgroundColor(this.selectedSubCategory === sub.name ? COLOR_PRIMARY : COLOR_FILTER_BG)
                      .justifyContent(FlexAlign.Center)

                      Text(sub.name)
                        .fontSize(FONT_LABEL)
                        .fontWeight(this.selectedSubCategory === sub.name ? FontWeight.Medium : FontWeight.Normal)
                        .fontColor(this.selectedSubCategory === sub.name ? COLOR_PRIMARY : COLOR_TEXT_BODY)
                        .margin({ top: 6 })
                    }
                    .onClick(() => { this.selectedSubCategory = sub.name; })
                  }
                })
              }
              .columnsTemplate('1fr 1fr 1fr 1fr')
              .rowsGap(12)
              .columnsGap(4)
              .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8, bottom: 8 })
            }
          } else {
            // 收入：宫格
            Grid() {
              ForEach(INCOME_CATEGORIES, (item: CategoryItem) => {
                GridItem() {
                  Column() {
                    Column() {
                      Text(item.icon)
                        .fontSize(28)
                    }
                    .width(64)
                    .height(64)
                    .borderRadius(RADIUS_CARD)
                    .backgroundColor(this.selectedParentCategory === item.name ? COLOR_INCOME : COLOR_FILTER_BG)
                    .justifyContent(FlexAlign.Center)

                    Text(item.name)
                      .fontSize(FONT_LABEL)
                      .fontWeight(this.selectedParentCategory === item.name ? FontWeight.Medium : FontWeight.Normal)
                      .fontColor(this.selectedParentCategory === item.name ? COLOR_INCOME : COLOR_TEXT_BODY)
                      .margin({ top: 6 })
                      .maxLines(1)
                  }
                  .onClick(() => { this.selectedParentCategory = item.name; })
                }
              })
            }
            .columnsTemplate('1fr 1fr 1fr 1fr')
            .rowsGap(12)
            .columnsGap(4)
            .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8, bottom: 8 })
          }
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      // 金额显示 + 备注（始终可见）
      Row() {
        Text(this.amount || '0.00')
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.billType === BillType.EXPENSE ? COLOR_PRIMARY : COLOR_INCOME)
          .margin({ right: 12 })
        TextInput({ placeholder: '点击输入备注...', text: this.remark })
          .fontSize(FONT_BODY)
          .height(44)
          .backgroundColor(COLOR_CARD_BG)
          .border({ width: 0.5, color: COLOR_DIVIDER })
          .borderRadius(RADIUS_BUTTON)
          .padding({ left: 16, right: 16 })
          .layoutWeight(1)
          .onChange((value: string) => {
            this.remark = value;
            this.triggerAISuggestion();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding(SPACING_CARD_PADDING)
      .borderRadius(RADIUS_CARD)
      .backgroundColor(COLOR_INPUT_BG)
      .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 8, bottom: 4 })

      // 数字键盘（始终可见）
      Column() {
        this.KeyRow(['7', '8', '9', '⌫'])
        this.KeyRow(['4', '5', '6', '.'])
        this.KeyRow(['1', '2', '3', '完成'])
        Row() {
          Button('0')
            .layoutWeight(2)
            .height(56)
            .fontSize(22)
            .backgroundColor(COLOR_CARD_BG)
            .fontColor(COLOR_TEXT_DARK)
            .margin(1)
            .borderRadius(8)
            .onClick(() => this.onKeyPress('0'))
          Button('')
            .layoutWeight(1)
            .height(56)
            .margin(1)
            .backgroundColor('#00000000')
            .enabled(false)
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 4, bottom: 12 })
    }
    .width('100%')
    .constraintSize({ maxHeight: '70%' })
    .borderRadius({ topLeft: 24, topRight: 24 })
    .backgroundColor(COLOR_CARD_BG)
  }

  @Builder
  KeyRow(keys: string[]) {
    Row() {
      ForEach(keys, (key: string) => {
        this.KeyButton(key)
      })
    }
    .width('100%')
  }

  @Builder
  KeyButton(key: string) {
    if (key === '⌫') {
      Button() {
        Text('⌫').fontSize(20).fontColor(COLOR_TEXT_BODY)
      }
      .layoutWeight(1)
      .height(56)
      .margin(1)
      .backgroundColor(COLOR_FILTER_BG)
      .borderRadius(8)
      .onClick(() => this.onKeyPress(key))
    } else if (key === '完成') {
      Button('完成')
        .layoutWeight(1)
        .height(56)
        .margin(1)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .backgroundColor(this.amount ? COLOR_PRIMARY : COLOR_DRAG_HANDLE)
        .fontColor('#FFF')
        .borderRadius(8)
        .onClick(() => this.onKeyPress(key))
    } else {
      Button(key)
        .layoutWeight(1)
        .height(56)
        .margin(1)
        .fontSize(22)
        .backgroundColor(COLOR_CARD_BG)
        .fontColor(COLOR_TEXT_DARK)
        .border({ width: 0.5, color: COLOR_DIVIDER })
        .borderRadius(8)
        .onClick(() => this.onKeyPress(key))
    }
  }
}
