import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { getStore } from '../database/DatabaseHelper';
import { Budget } from '../model/Budget';

export class BudgetManager {
  private context: common.Context;

  constructor(context: common.Context) {
    this.context = context;
  }

  private getDbStore(): Promise<relationalStore.RdbStore> {
    return getStore(this.context);
  }

  async setBudget(budget: Budget): Promise<void> {
    const dbStore = await this.getDbStore();
    const existing = await this.getBudgetByCategory(budget.month, budget.category);
    if (existing) {
      const valueBucket: relationalStore.ValuesBucket = { 'amount': budget.amount };
      const predicates = new relationalStore.RdbPredicates('budget');
      predicates.equalTo('id', existing.id);
      return new Promise<void>((resolve, reject) => {
        dbStore.update(valueBucket, predicates, (err) => {
          if (err) { reject(err); } else { resolve(); }
        });
      });
    }
    const valueBucket: relationalStore.ValuesBucket = {
      'category': budget.category,
      'amount': budget.amount,
      'month': budget.month
    };
    return new Promise<void>((resolve, reject) => {
      dbStore.insert('budget', valueBucket, (err) => {
        if (err) { reject(err); } else { resolve(); }
      });
    });
  }

  async getBudgetByCategory(month: string, category: string): Promise<Budget | null> {
    const dbStore = await this.getDbStore();
    const predicates = new relationalStore.RdbPredicates('budget');
    predicates.equalTo('month', month);
    predicates.equalTo('category', category);
    return new Promise<Budget | null>((resolve, reject) => {
      dbStore.query(predicates, (err, resultSet) => {
        if (err) {
          reject(err);
          return;
        }
        if (resultSet.goToFirstRow()) {
          const budget: Budget = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            category: resultSet.getString(resultSet.getColumnIndex('category')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            month: resultSet.getString(resultSet.getColumnIndex('month'))
          };
          resultSet.close();
          resolve(budget);
        } else {
          resultSet.close();
          resolve(null);
        }
      });
    });
  }

  async getMonthBudgets(month: string): Promise<Budget[]> {
    const dbStore = await this.getDbStore();
    const predicates = new relationalStore.RdbPredicates('budget');
    predicates.equalTo('month', month);
    return new Promise<Budget[]>((resolve, reject) => {
      dbStore.query(predicates, (err, resultSet) => {
        if (err) {
          reject(err);
          return;
        }
        const budgets: Budget[] = [];
        while (resultSet.goToNextRow()) {
          budgets.push({
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            category: resultSet.getString(resultSet.getColumnIndex('category')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            month: resultSet.getString(resultSet.getColumnIndex('month'))
          });
        }
        resultSet.close();
        resolve(budgets);
      });
    });
  }

  async getTotalBudget(month: string): Promise<number> {
    const budget = await this.getBudgetByCategory(month, 'total');
    return budget !== null ? budget.amount : 0;
  }

  async setTotalBudget(month: string, amount: number): Promise<void> {
    await this.setBudget({ id: 0, category: 'total', amount, month });
  }
}
