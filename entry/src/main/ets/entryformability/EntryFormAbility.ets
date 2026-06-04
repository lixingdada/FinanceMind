import { formBindingData, FormExtensionAbility, formInfo } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { BillManager } from '../manager/BillManager';
import { BudgetManager } from '../manager/BudgetManager';
import { BillType } from '../model/Bill';
import { getCategoryIcon } from '../model/Category';

export default class EntryFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    return this.createFormData();
  }

  onUpdateForm(formId: string): void {
    const data = this.createFormData();
    formBindingData.createFormBindingData(data);
  }

  onCastToNormalForm(formId: string): void {
    // Called when the form is converted to normal size
  }

  onFormEvent(formId: string, message: string): void {
    // Handle form events
  }

  private createFormData(): formBindingData.FormBindingData {
    const now = new Date();
    const yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;

    // Initialize with default data - will be updated asynchronously
    const initData: Record<string, string | number> = {
      'balance': '0.00',
      'todayExpense': '0.00',
      'budgetPercent': '0',
      'budgetColor': '#2ED573',
      'recent1': '',
      'recent2': '',
      'recent3': ''
    };

    // Load data asynchronously
    this.loadDataAsync(yearMonth, today);

    return formBindingData.createFormBindingData(initData);
  }

  private async loadDataAsync(yearMonth: string, today: string): Promise<void> {
    try {
      const context = this.context;
      const billManager = new BillManager(context);
      const budgetManager = new BudgetManager(context);

      const summary = await billManager.getMonthSummary(yearMonth);
      const balance = summary.income - summary.expense;

      const todayBills = await billManager.getBillsByDateRange(today, today);
      let todayExpense = 0;
      for (const b of todayBills) {
        if (b.type === BillType.EXPENSE) {
          todayExpense += b.amount;
        }
      }

      const totalBudget = await budgetManager.getTotalBudget(yearMonth);
      const percent = totalBudget > 0 ? Math.min((summary.expense / totalBudget) * 100, 100) : 0;

      // Form data update would go here
      // Note: In actual usage, use formProvider.updateForm() to push updates
    } catch (e) {
      // Silently handle
    }
  }
}
