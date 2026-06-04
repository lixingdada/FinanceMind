export interface CategoryItem {
  name: string;
  icon: string;
  color: string;
}

export interface DBCategory {
  id: number;
  name: string;
  parentId: number;
  icon: string;
  color: string;
  type: number;
}

export interface SubCategory {
  name: string;
  icon: string;
}

export interface ExpenseCategoryNode {
  name: string;
  icon: string;
  color: string;
  children: SubCategory[];
}

// PRD-defined two-level expense categories
export const EXPENSE_CATEGORIES_TREE: ExpenseCategoryNode[] = [
  {
    name: '餐饮', icon: '🍜', color: '#FF6B6B',
    children: [
      { name: '早餐', icon: '🥐' },
      { name: '午餐', icon: '🍱' },
      { name: '晚餐', icon: '🍲' },
      { name: '外卖', icon: '🛵' },
      { name: '咖啡/饮品', icon: '☕' }
    ]
  },
  {
    name: '交通', icon: '🚇', color: '#4ECDC4',
    children: [
      { name: '地铁/公交', icon: '🚌' },
      { name: '打车/网约车', icon: '🚕' },
      { name: '停车', icon: '🅿️' },
      { name: '加油', icon: '⛽' },
      { name: '高铁/机票', icon: '✈️' }
    ]
  },
  {
    name: '购物', icon: '🛍', color: '#FF9F43',
    children: [
      { name: '日常用品', icon: '🧻' },
      { name: '服装', icon: '👗' },
      { name: '数码电子', icon: '📱' },
      { name: '美妆个护', icon: '💄' }
    ]
  },
  {
    name: '居家', icon: '🏠', color: '#A67C5B',
    children: [
      { name: '房租/房贷', icon: '🏘️' },
      { name: '水电费', icon: '💡' },
      { name: '物业', icon: '🏢' },
      { name: '家具/装修', icon: '🛋️' }
    ]
  },
  {
    name: '娱乐', icon: '🎮', color: '#F368E0',
    children: [
      { name: '电影/演出', icon: '🎬' },
      { name: '游戏', icon: '🎮' },
      { name: '旅游', icon: '✈️' },
      { name: '运动健身', icon: '🏃' }
    ]
  },
  {
    name: '医疗', icon: '💊', color: '#EE5A24',
    children: [
      { name: '就诊/药品', icon: '🏥' },
      { name: '体检', icon: '🩺' },
      { name: '保险', icon: '🛡️' }
    ]
  },
  {
    name: '教育', icon: '📚', color: '#6C5CE7',
    children: [
      { name: '课程/培训', icon: '🎓' },
      { name: '书籍文具', icon: '📖' }
    ]
  },
  {
    name: '其他', icon: '💡', color: '#7BED9F',
    children: [
      { name: '其他支出', icon: '💡' }
    ]
  }
];

// Flattened expense categories for backward compatibility
export const EXPENSE_CATEGORIES: CategoryItem[] = EXPENSE_CATEGORIES_TREE.map((cat: ExpenseCategoryNode): CategoryItem => ({
  name: cat.name,
  icon: cat.icon,
  color: cat.color
}));

// Preset income categories
export const INCOME_CATEGORIES: CategoryItem[] = [
  { name: '工资', icon: '💰', color: '#2ED573' },
  { name: '兼职', icon: '🔧', color: '#1E90FF' },
  { name: '理财', icon: '📈', color: '#FFA502' },
  { name: '红包', icon: '🧧', color: '#FF6B81' },
  { name: '报销', icon: '🧾', color: '#A29BFE' },
  { name: '其他', icon: '💡', color: '#7BED9F' }
];

export function getCategoryIcon(name: string, isExpense: boolean): string {
  if (isExpense) {
    // Search in tree including sub-categories
    for (const cat of EXPENSE_CATEGORIES_TREE) {
      if (cat.name === name) return cat.icon;
      for (const sub of cat.children) {
        if (sub.name === name) return sub.icon;
      }
    }
  } else {
    const found: CategoryItem | undefined = INCOME_CATEGORIES.find((c: CategoryItem) => c.name === name);
    if (found !== undefined) {
      return found.icon;
    }
  }
  return '💡';
}

export function getCategoryColor(name: string, isExpense: boolean): string {
  if (isExpense) {
    for (const cat of EXPENSE_CATEGORIES_TREE) {
      if (cat.name === name) return cat.color;
      for (const sub of cat.children) {
        if (sub.name === name) return cat.color;
      }
    }
  } else {
    const found: CategoryItem | undefined = INCOME_CATEGORIES.find((c: CategoryItem) => c.name === name);
    if (found !== undefined) {
      return found.color;
    }
  }
  return '#7BED9F';
}

export function getParentCategoryName(subName: string): string {
  for (const cat of EXPENSE_CATEGORIES_TREE) {
    for (const sub of cat.children) {
      if (sub.name === subName) return cat.name;
    }
  }
  return subName;
}
