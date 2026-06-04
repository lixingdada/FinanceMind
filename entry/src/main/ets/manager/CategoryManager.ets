import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { getStore } from '../database/DatabaseHelper';
import { DBCategory } from '../model/Category';

export class CategoryManager {
  private context: common.Context;

  constructor(context: common.Context) {
    this.context = context;
  }

  async getParentCategories(type: number): Promise<DBCategory[]> {
    const rdb = await getStore(this.context);
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('type', type).equalTo('parent_id', 0);
    const resultSet = await rdb.query(predicates);
    const categories: DBCategory[] = [];
    while (resultSet.goToNextRow()) {
      categories.push({
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        name: resultSet.getString(resultSet.getColumnIndex('name')),
        parentId: resultSet.getLong(resultSet.getColumnIndex('parent_id')),
        icon: resultSet.getString(resultSet.getColumnIndex('icon')),
        color: resultSet.getString(resultSet.getColumnIndex('color')),
        type: resultSet.getLong(resultSet.getColumnIndex('type'))
      });
    }
    resultSet.close();
    return categories;
  }

  async getSubCategories(parentId: number): Promise<DBCategory[]> {
    const rdb = await getStore(this.context);
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('parent_id', parentId);
    const resultSet = await rdb.query(predicates);
    const categories: DBCategory[] = [];
    while (resultSet.goToNextRow()) {
      categories.push({
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        name: resultSet.getString(resultSet.getColumnIndex('name')),
        parentId: resultSet.getLong(resultSet.getColumnIndex('parent_id')),
        icon: resultSet.getString(resultSet.getColumnIndex('icon')),
        color: resultSet.getString(resultSet.getColumnIndex('color')),
        type: resultSet.getLong(resultSet.getColumnIndex('type'))
      });
    }
    resultSet.close();
    return categories;
  }

  async getAllCategories(type: number): Promise<DBCategory[]> {
    const rdb = await getStore(this.context);
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('type', type);
    const resultSet = await rdb.query(predicates);
    const categories: DBCategory[] = [];
    while (resultSet.goToNextRow()) {
      categories.push({
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        name: resultSet.getString(resultSet.getColumnIndex('name')),
        parentId: resultSet.getLong(resultSet.getColumnIndex('parent_id')),
        icon: resultSet.getString(resultSet.getColumnIndex('icon')),
        color: resultSet.getString(resultSet.getColumnIndex('color')),
        type: resultSet.getLong(resultSet.getColumnIndex('type'))
      });
    }
    resultSet.close();
    return categories;
  }

  async getSubCategoryNames(parentName: string, type: number): Promise<string[]> {
    const rdb = await getStore(this.context);
    const predicates = new relationalStore.RdbPredicates('categories');
    // Find parent id by name
    const parentPreds = new relationalStore.RdbPredicates('categories');
    parentPreds.equalTo('name', parentName).equalTo('type', type);
    const parentRs = await rdb.query(parentPreds);
    if (!parentRs.goToFirstRow()) {
      parentRs.close();
      return [];
    }
    const parentId = parentRs.getLong(parentRs.getColumnIndex('id'));
    parentRs.close();

    predicates.equalTo('parent_id', parentId);
    const resultSet = await rdb.query(predicates);
    const names: string[] = [];
    while (resultSet.goToNextRow()) {
      names.push(resultSet.getString(resultSet.getColumnIndex('name')));
    }
    resultSet.close();
    return names;
  }

  async addCustomCategory(name: string, icon: string, color: string, parentId: number, type: number): Promise<number> {
    const rdb = await getStore(this.context);
    const valueBucket: relationalStore.ValuesBucket = {
      name: name,
      parent_id: parentId,
      icon: icon,
      color: color,
      type: type
    };
    return rdb.insert('categories', valueBucket);
  }

  async deleteCategory(id: number): Promise<void> {
    const rdb = await getStore(this.context);
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('id', id);
    await rdb.delete(predicates);
  }

  async getCategoryByName(name: string, type: number): Promise<DBCategory | null> {
    const rdb = await getStore(this.context);
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('name', name).equalTo('type', type);
    const resultSet = await rdb.query(predicates);
    if (!resultSet.goToFirstRow()) {
      resultSet.close();
      return null;
    }
    const cat: DBCategory = {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      name: resultSet.getString(resultSet.getColumnIndex('name')),
      parentId: resultSet.getLong(resultSet.getColumnIndex('parent_id')),
      icon: resultSet.getString(resultSet.getColumnIndex('icon')),
      color: resultSet.getString(resultSet.getColumnIndex('color')),
      type: resultSet.getLong(resultSet.getColumnIndex('type'))
    };
    resultSet.close();
    return cat;
  }
}
