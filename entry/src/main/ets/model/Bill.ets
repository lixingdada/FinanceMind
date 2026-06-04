export enum BillType {
  EXPENSE = 0,
  INCOME = 1
}

export interface Bill {
  id: number;
  type: BillType;
  amount: number;
  category: string;
  remark: string;
  date: string;
  createTime: number;
}

export interface MonthSummary {
  income: number;
  expense: number;
}

export interface MonthTrend {
  month: string;
  income: number;
  expense: number;
}

export interface CategoryData {
  name: string;
  amount: number;
  color: string;
}
