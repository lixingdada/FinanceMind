import { EXPENSE_CATEGORIES_TREE, ExpenseCategoryNode, SubCategory, INCOME_CATEGORIES, CategoryItem, getParentCategoryName } from '../model/Category';
import { Bill, BillType } from '../model/Bill';
import { BillManager } from '../manager/BillManager';
import { parseAccountingText, suggestCategory, ParsedBillResult, CategorySuggestion } from '../service/AIService';
import { router } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';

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
  // NLP state
  @State nlpText: string = '';
  @State nlpLoading: boolean = false;
  @State nlpResultMessage: string = '';
  @State showNLP: boolean = true;
  // AI category suggestion state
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

  async onNLPSubmit(): Promise<void> {
    const text: string = this.nlpText.trim();
    if (!text || this.nlpLoading) {
      return;
    }

    this.nlpLoading = true;
    this.nlpResultMessage = '';

    const result: ParsedBillResult | null = await parseAccountingText(getContext(this), text);
    this.nlpLoading = false;

    if (result === null || result.amount <= 0) {
      this.nlpResultMessage = '未能识别，请手动填写';
      setTimeout(() => { this.nlpResultMessage = ''; }, 2500);
      return;
    }

    const parsed: ParsedBillResult = result;
    this.amount = parsed.amount.toString();
    this.remark = parsed.remark || '';
    this.date = parsed.date || this.date;
    this.billType = parsed.billType;

    if (parsed.billType === BillType.EXPENSE) {
      const parentName: string = getParentCategoryName(parsed.category);
      const foundParent: ExpenseCategoryNode | undefined = EXPENSE_CATEGORIES_TREE.find((c: ExpenseCategoryNode) => c.name === parentName);
      if (foundParent !== undefined) {
        const parent: ExpenseCategoryNode = foundParent;
        this.selectedParentCategory = parentName;
        this.subCategories = parent.children;
        const foundSub: SubCategory | undefined = parent.children.find((s: SubCategory) => s.name === parsed.category);
        if (foundSub !== undefined) {
          this.selectedSubCategory = foundSub.name;
        } else {
          this.selectedSubCategory = parent.children[0].name || parsed.category;
        }
      } else {
        this.selectedParentCategory = '其他';
        this.selectedSubCategory = '其他支出';
        const otherParent: ExpenseCategoryNode | undefined = EXPENSE_CATEGORIES_TREE.find((c: ExpenseCategoryNode) => c.name === '其他');
        this.subCategories = otherParent !== undefined ? otherParent.children : [];
      }
    } else {
      this.updateSubCategories();
      const foundIncome: CategoryItem | undefined = INCOME_CATEGORIES.find((c: CategoryItem) => c.name === parsed.category);
      if (foundIncome !== undefined) {
        this.selectedParentCategory = foundIncome.name;
      }
    }

    this.nlpResultMessage = 'AI 识别成功，请确认后保存';
    this.showNLP = false;
    setTimeout(() => { this.nlpResultMessage = ''; }, 3000);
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

  // Debounced AI category suggestion on remark change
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

  // Record user correction for learning
  async recordCorrection(): Promise<void> {
    if (!this.aiSuggestedCategory || !this.showAISuggestion) return;
    const userCategory = this.getSelectedCategory();
    if (userCategory === this.aiSuggestedCategory) return;
    // Store correction in preferences for future prompts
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
      // Keep last 50 corrections
      const trimmed = corrections.slice(-50);
      await pref.put('ai_corrections_log', JSON.stringify(trimmed));
      await pref.flush();
    } catch (_e) {
      // Silently fail - corrections are non-critical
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
      // Type tabs + close button
      Row() {
        Row() {
          Button('支出')
            .fontSize(14)
            .height(32)
            .borderRadius(16)
            .backgroundColor(this.billType === BillType.EXPENSE ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.billType === BillType.EXPENSE ? '#FFF' : '#666')
            .onClick(() => this.onTypeChange(BillType.EXPENSE))
          Button('收入')
            .fontSize(14)
            .height(32)
            .borderRadius(16)
            .backgroundColor(this.billType === BillType.INCOME ? '#2ED573' : '#F0F0F0')
            .fontColor(this.billType === BillType.INCOME ? '#FFF' : '#666')
            .margin({ left: 12 })
            .onClick(() => this.onTypeChange(BillType.INCOME))
        }

        Button() {
          Text('×')
            .fontSize(22)
            .fontWeight(FontWeight.Lighter)
            .fontColor('#999')
        }
        .backgroundColor(Color.Transparent)
        .width(32)
        .height(32)
        .onClick(() => { this.controller.close(); })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      // NLP natural language input section
      if (this.showNLP) {
        Row() {
          TextInput({ placeholder: '试试说：今天午饭花了35元', text: this.nlpText })
            .fontSize(13)
            .height(40)
            .backgroundColor('#F8F8F8')
            .borderRadius(20)
            .layoutWeight(1)
            .onChange((value: string) => { this.nlpText = value; })
            .onSubmit(() => { this.onNLPSubmit(); })
          if (this.nlpLoading) {
            LoadingProgress()
              .width(24).height(24)
              .margin({ left: 8 })
          } else if (this.nlpText.trim().length > 0) {
            Button('识别')
              .fontSize(13)
              .height(36)
              .borderRadius(18)
              .backgroundColor('#FF6B6B')
              .fontColor('#FFF')
              .padding({ left: 14, right: 14 })
              .margin({ left: 8 })
              .onClick(() => { this.onNLPSubmit(); })
          }
          Button('📷')
            .fontSize(18)
            .height(36)
            .borderRadius(18)
            .backgroundColor('#F0F0F0')
            .fontColor('#666')
            .padding({ left: 10, right: 10 })
            .margin({ left: 4 })
            .onClick(() => {
              this.controller.close();
              router.pushUrl({ url: 'pages/OCRPage' });
            })
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 4, bottom: 4 })
      }

      // NLP result message
      if (this.nlpResultMessage) {
        Text(this.nlpResultMessage)
          .fontSize(12)
          .fontColor(this.nlpResultMessage.includes('成功') ? '#2ED573' : '#FF6B6B')
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 2, bottom: 2 })
      }

      if (this.billType === BillType.EXPENSE) {
        // Expense: two-level category selection
        // Level 1: Parent categories (scrollable row)
        Scroll() {
          Row() {
            ForEach(this.expenseParentNames, (name: string) => {
              Button(name)
                .fontSize(12)
                .height(30)
                .borderRadius(15)
                .backgroundColor(this.selectedParentCategory === name ? '#FF6B6B' : '#F0F0F0')
                .fontColor(this.selectedParentCategory === name ? '#FFF' : '#666')
                .padding({ left: 12, right: 12 })
                .margin({ right: 8 })
                .onClick(() => { this.onExpenseParentSelected(name); })
            })
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(42)

        // AI suggestion indicator
        if (this.showAISuggestion && this.billType === BillType.EXPENSE) {
          Text('AI 推荐: ' + this.aiSuggestedCategory)
            .fontSize(12)
            .fontColor('#FF6B6B')
            .width('100%')
            .padding({ left: 16, top: 2, bottom: 2 })
        }

        // Level 2: Sub-categories (grid)
        if (this.subCategories.length > 0) {
          Grid() {
            ForEach(this.subCategories, (sub: SubCategory) => {
              GridItem() {
                Column() {
                  Text(sub.icon)
                    .fontSize(24)
                    .padding({ bottom: 4 })
                  Text(sub.name)
                    .fontSize(11)
                    .fontWeight(this.selectedSubCategory === sub.name ? FontWeight.Bold : FontWeight.Normal)
                    .fontColor(this.selectedSubCategory === sub.name ? '#FFF' : '#999')
                }
                .width(68)
                .padding(8)
                .borderRadius(10)
                .backgroundColor(this.selectedSubCategory === sub.name ? '#FF6B6B' : '#F5F5F5')
                .shadow(this.selectedSubCategory === sub.name ? {
                  radius: 8,
                  color: '#30FF6B6B',
                  offsetY: 2
                } : undefined)
                .scale(this.selectedSubCategory === sub.name ? { x: 1.05, y: 1.05 } : { x: 1, y: 1 })
                .animation({ duration: 200, curve: Curve.EaseOut })
                .onClick(() => { this.selectedSubCategory = sub.name; })
              }
            })
          }
          .columnsTemplate('1fr 1fr 1fr 1fr')
          .rowsGap(6)
          .columnsGap(6)
          .padding({ left: 16, right: 16, top: 8, bottom: 4 })
          .height(80)
        }
      } else {
        // Income: flat category grid
        Grid() {
          ForEach(INCOME_CATEGORIES, (item: CategoryItem) => {
            GridItem() {
              Column() {
                Text(item.icon)
                  .fontSize(28)
                  .padding({ bottom: 4 })
                Text(item.name)
                  .fontSize(12)
                  .fontWeight(this.selectedParentCategory === item.name ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.selectedParentCategory === item.name ? '#FFF' : '#999')
              }
              .width(68)
              .padding(8)
              .borderRadius(10)
              .backgroundColor(this.selectedParentCategory === item.name ? item.color : '#F5F5F5')
              .shadow(this.selectedParentCategory === item.name ? {
                radius: 8,
                color: item.color + '60',
                offsetY: 2
              } : undefined)
              .scale(this.selectedParentCategory === item.name ? { x: 1.05, y: 1.05 } : { x: 1, y: 1 })
              .animation({ duration: 200, curve: Curve.EaseOut })
              .onClick(() => { this.selectedParentCategory = item.name; })
            }
          })
        }
        .columnsTemplate('1fr 1fr 1fr 1fr')
        .rowsGap(8)
        .columnsGap(8)
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .height(100)
      }

      // Amount display & remark
      Row() {
        Text(this.amount || '0.00')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.billType === BillType.EXPENSE ? '#FF4D4F' : '#2ED573')
          .layoutWeight(1)
        TextInput({ placeholder: '点击输入备注...', text: this.remark })
          .fontSize(13)
          .height(36)
          .backgroundColor('#00000000')
          .textAlign(TextAlign.End)
          .layoutWeight(1)
          .onChange((value: string) => {
            this.remark = value;
            this.triggerAISuggestion();
          })
      }
      .width('100%')
      .padding(12)
      .borderRadius(12)
      .backgroundColor('#F5F5F5')
      .margin({ left: 20, right: 20, top: 8, bottom: 8 })

      // Numeric keypad
      Column() {
        this.KeyRow(['7', '8', '9', '⌫'])
        this.KeyRow(['4', '5', '6', '.'])
        this.KeyRow(['1', '2', '3', '完成'])
        Row() {
          Button('0')
            .layoutWeight(3)
            .height(48)
            .margin(3)
            .fontSize(20)
            .backgroundColor('#FFF')
            .fontColor('#333')
            .border({ width: 0.5, color: '#E8E8E8' })
            .borderRadius(8)
            .onClick(() => this.onKeyPress('0'))
          Button('')
            .layoutWeight(1)
            .height(48)
            .margin(3)
            .backgroundColor('#00000000')
            .enabled(false)
        }
        .width('100%')
      }
      .width('100%')
      .padding(12)
    }
    .width('100%')
    .padding({ bottom: 16 })
    .backgroundColor('#FFF')
    .borderRadius({ topLeft: 20, topRight: 20 })
  }

  @Builder
  KeyRow(keys: string[]) {
    Row() {
      ForEach(keys, (key: string) => {
        this.KeyButton(key, 1)
      })
    }
    .width('100%')
  }

  @Builder
  KeyButton(key: string, flex: number) {
    if (key === '⌫') {
      Button() {
        Text('⌫').fontSize(20).fontColor('#333')
      }
      .layoutWeight(flex)
      .height(48)
      .margin(3)
      .backgroundColor('#F0F0F0')
      .borderRadius(8)
      .onClick(() => this.onKeyPress(key))
    } else if (key === '完成') {
      Button('完成')
        .layoutWeight(flex)
        .height(48)
        .margin(3)
        .fontSize(16)
        .backgroundColor(this.amount ? '#FF6B6B' : '#E0E0E0')
        .fontColor('#FFF')
        .borderRadius(8)
        .onClick(() => this.onKeyPress(key))
    } else {
      Button(key)
        .layoutWeight(flex)
        .height(48)
        .margin(3)
        .fontSize(20)
        .backgroundColor('#FFF')
        .fontColor('#333')
        .border({ width: 0.5, color: '#E8E8E8' })
        .borderRadius(8)
        .onClick(() => this.onKeyPress(key))
    }
  }
}
