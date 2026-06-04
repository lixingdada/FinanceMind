import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { getStore } from '../database/DatabaseHelper';
import { Bill, BillType, MonthSummary, MonthTrend } from '../model/Bill';

export class BillManager {
  private context: common.Context;

  constructor(context: common.Context) {
    this.context = context;
  }

  private getDbStore(): Promise<relationalStore.RdbStore> {
    return getStore(this.context);
  }

  async addBill(bill: Bill): Promise<number> {
    const dbStore = await this.getDbStore();
    const valueBucket: relationalStore.ValuesBucket = {
      'type': bill.type,
      'amount': bill.amount,
      'category': bill.category,
      'remark': bill.remark,
      'date': bill.date,
      'createTime': bill.createTime
    };
    return new Promise<number>((resolve, reject) => {
      dbStore.insert('bill', valueBucket, (err, rowId) => {
        if (err) {
          reject(err);
        } else {
          resolve(rowId);
        }
      });
    });
  }

  async updateBill(bill: Bill): Promise<void> {
    const dbStore = await this.getDbStore();
    const valueBucket: relationalStore.ValuesBucket = {
      'type': bill.type,
      'amount': bill.amount,
      'category': bill.category,
      'remark': bill.remark,
      'date': bill.date
    };
    const predicates = new relationalStore.RdbPredicates('bill');
    predicates.equalTo('id', bill.id);
    return new Promise<void>((resolve, reject) => {
      dbStore.update(valueBucket, predicates, (err) => {
        if (err) {
          reject(err);
        } else {
          resolve();
        }
      });
    });
  }

  async deleteBill(id: number): Promise<void> {
    const dbStore = await this.getDbStore();
    const predicates = new relationalStore.RdbPredicates('bill');
    predicates.equalTo('id', id);
    return new Promise<void>((resolve, reject) => {
      dbStore.delete(predicates, (err) => {
        if (err) {
          reject(err);
        } else {
          resolve();
        }
      });
    });
  }

  async getBillsByMonth(yearMonth: string): Promise<Bill[]> {
    const dbStore = await this.getDbStore();
    const predicates = new relationalStore.RdbPredicates('bill');
    predicates.like('date', `${yearMonth}%`);
    predicates.orderByDesc('date');
    return this.queryBills(dbStore, predicates);
  }

  async getBillsByDateRange(startDate: string, endDate: string): Promise<Bill[]> {
    const dbStore = await this.getDbStore();
    const predicates = new relationalStore.RdbPredicates('bill');
    predicates.between('date', startDate, endDate);
    predicates.orderByDesc('date');
    return this.queryBills(dbStore, predicates);
  }

  async getRecentBills(count: number): Promise<Bill[]> {
    const dbStore = await this.getDbStore();
    const predicates = new relationalStore.RdbPredicates('bill');
    predicates.orderByDesc('createTime');
    predicates.limitAs(count);
    return this.queryBills(dbStore, predicates);
  }

  private queryBills(dbStore: relationalStore.RdbStore, predicates: relationalStore.RdbPredicates): Promise<Bill[]> {
    return new Promise<Bill[]>((resolve, reject) => {
      dbStore.query(predicates, (err, resultSet) => {
        if (err) {
          reject(err);
          return;
        }
        const bills: Bill[] = [];
        while (resultSet.goToNextRow()) {
          bills.push(this.buildBillFromResult(resultSet));
        }
        resultSet.close();
        resolve(bills);
      });
    });
  }

  private buildBillFromResult(resultSet: relationalStore.ResultSet): Bill {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      type: resultSet.getLong(resultSet.getColumnIndex('type')),
      amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
      category: resultSet.getString(resultSet.getColumnIndex('category')),
      remark: resultSet.getString(resultSet.getColumnIndex('remark')),
      date: resultSet.getString(resultSet.getColumnIndex('date')),
      createTime: resultSet.getLong(resultSet.getColumnIndex('createTime'))
    };
  }

  async getMonthSummary(yearMonth: string): Promise<MonthSummary> {
    const bills = await this.getBillsByMonth(yearMonth);
    let income = 0;
    let expense = 0;
    for (const bill of bills) {
      if (bill.type === BillType.INCOME) {
        income += bill.amount;
      } else {
        expense += bill.amount;
      }
    }
    return { income, expense };
  }

  async getCategoryExpenseSummary(yearMonth: string): Promise<Map<string, number>> {
    const bills = await this.getBillsByMonth(yearMonth);
    const summary = new Map<string, number>();
    for (const bill of bills) {
      if (bill.type === BillType.EXPENSE) {
        const current = summary.get(bill.category) ?? 0;
        summary.set(bill.category, current + bill.amount);
      }
    }
    return summary;
  }

  async getMonthTrends(months: string[]): Promise<MonthTrend[]> {
    const result: MonthTrend[] = [];
    for (const month of months) {
      const summary = await this.getMonthSummary(month);
      result.push({ month, income: summary.income, expense: summary.expense });
    }
    return result;
  }
}
