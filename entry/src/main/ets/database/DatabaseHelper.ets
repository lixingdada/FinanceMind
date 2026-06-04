import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'FinanceMind.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

const SQL_CREATE_BILL = `
  CREATE TABLE IF NOT EXISTS bill (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type INTEGER NOT NULL,
    amount REAL NOT NULL,
    category TEXT NOT NULL,
    remark TEXT DEFAULT '',
    date TEXT NOT NULL,
    createTime INTEGER NOT NULL
  )
`;

const SQL_CREATE_BUDGET = `
  CREATE TABLE IF NOT EXISTS budget (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    category TEXT NOT NULL,
    amount REAL NOT NULL,
    month TEXT NOT NULL
  )
`;

const SQL_CREATE_CATEGORIES = `
  CREATE TABLE IF NOT EXISTS categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    parent_id INTEGER DEFAULT 0,
    icon TEXT DEFAULT '',
    color TEXT DEFAULT '',
    type INTEGER NOT NULL
  )
`;

const SQL_CREATE_AI_CORRECTIONS = `
  CREATE TABLE IF NOT EXISTS ai_corrections (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    input_text TEXT,
    ai_category TEXT,
    user_category TEXT,
    created_at INTEGER
  )
`;

const SQL_SEED_EXPENSE_CATEGORIES = `
  INSERT OR IGNORE INTO categories (id, name, parent_id, icon, color, type) VALUES
  (1, '餐饮', 0, '🍜', '#FF6B6B', 0),
  (2, '早餐', 1, '🥐', '#FF6B6B', 0),
  (3, '午餐', 1, '🍱', '#FF6B6B', 0),
  (4, '晚餐', 1, '🍲', '#FF6B6B', 0),
  (5, '外卖', 1, '🛵', '#FF6B6B', 0),
  (6, '咖啡/饮品', 1, '☕', '#FF6B6B', 0),
  (7, '交通', 0, '🚇', '#4ECDC4', 0),
  (8, '地铁/公交', 7, '🚌', '#4ECDC4', 0),
  (9, '打车/网约车', 7, '🚕', '#4ECDC4', 0),
  (10, '停车', 7, '🅿️', '#4ECDC4', 0),
  (11, '加油', 7, '⛽', '#4ECDC4', 0),
  (12, '高铁/机票', 7, '✈️', '#4ECDC4', 0),
  (13, '购物', 0, '🛍', '#FF9F43', 0),
  (14, '日常用品', 13, '🧻', '#FF9F43', 0),
  (15, '服装', 13, '👗', '#FF9F43', 0),
  (16, '数码电子', 13, '📱', '#FF9F43', 0),
  (17, '美妆个护', 13, '💄', '#FF9F43', 0),
  (18, '居家', 0, '🏠', '#A67C5B', 0),
  (19, '房租/房贷', 18, '🏘️', '#A67C5B', 0),
  (20, '水电费', 18, '💡', '#A67C5B', 0),
  (21, '物业', 18, '🏢', '#A67C5B', 0),
  (22, '家具/装修', 18, '🛋️', '#A67C5B', 0),
  (23, '娱乐', 0, '🎮', '#F368E0', 0),
  (24, '电影/演出', 23, '🎬', '#F368E0', 0),
  (25, '游戏', 23, '🎮', '#F368E0', 0),
  (26, '旅游', 23, '✈️', '#F368E0', 0),
  (27, '运动健身', 23, '🏃', '#F368E0', 0),
  (28, '医疗', 0, '💊', '#EE5A24', 0),
  (29, '就诊/药品', 28, '🏥', '#EE5A24', 0),
  (30, '体检', 28, '🩺', '#EE5A24', 0),
  (31, '保险', 28, '🛡️', '#EE5A24', 0),
  (32, '教育', 0, '📚', '#6C5CE7', 0),
  (33, '课程/培训', 32, '🎓', '#6C5CE7', 0),
  (34, '书籍文具', 32, '📖', '#6C5CE7', 0),
  (35, '其他', 0, '💡', '#7BED9F', 0),
  (36, '其他支出', 35, '💡', '#7BED9F', 0)
`;

const SQL_SEED_INCOME_CATEGORIES = `
  INSERT OR IGNORE INTO categories (id, name, parent_id, icon, color, type) VALUES
  (50, '工资', 0, '💰', '#2ED573', 1),
  (51, '兼职', 0, '🔧', '#1E90FF', 1),
  (52, '理财', 0, '📈', '#FFA502', 1),
  (53, '红包', 0, '🧧', '#FF6B81', 1),
  (54, '报销', 0, '🧾', '#A29BFE', 1),
  (55, '其他收入', 0, '💡', '#7BED9F', 1)
`;

let store: relationalStore.RdbStore | null = null;

export function getStore(context: common.Context): Promise<relationalStore.RdbStore> {
  if (store) {
    return Promise.resolve(store);
  }
  return new Promise<relationalStore.RdbStore>((resolve, reject) => {
    relationalStore.getRdbStore(context, STORE_CONFIG, (err, rdbStore) => {
      if (err) {
        reject(err);
        return;
      }
      rdbStore.executeSql(SQL_CREATE_BILL);
      rdbStore.executeSql(SQL_CREATE_BUDGET);
      rdbStore.executeSql(SQL_CREATE_CATEGORIES);
      rdbStore.executeSql(SQL_CREATE_AI_CORRECTIONS);
      // Seed preset categories
      rdbStore.executeSql(SQL_SEED_EXPENSE_CATEGORIES);
      rdbStore.executeSql(SQL_SEED_INCOME_CATEGORIES);
      store = rdbStore;
      resolve(rdbStore);
    });
  });
}
