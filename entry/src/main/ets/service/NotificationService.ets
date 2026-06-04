import { common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { preferences } from '@kit.ArkData';
import { BillManager } from '../manager/BillManager';
import { BudgetManager } from '../manager/BudgetManager';

const PREF_NAME = 'FinanceMindSettings';
const LAST_CHECK_KEY = 'last_budget_check_date';
const LAST_OVERSPEND_KEY = 'last_overspend_notify_date';
const LAST_THRESHOLD_KEY = 'last_threshold_notify_date';

/**
 * 预算检查 + 智能提醒服务
 *
 * 触发时机：
 *  - 应用启动 / 回到前台时（MainTabPage.onPageShow）
 *  - 记账保存成功后（IndexPage.refreshData）
 *
 * 防重复策略：
 *  - 同一天最多发送一次同类通知
 *  - 阈值提醒和超支提醒独立计数
 */
export class NotificationService {
  private context: common.Context;
  private billManager: BillManager;
  private budgetManager: BudgetManager;

  constructor(context: common.Context) {
    this.context = context;
    this.billManager = new BillManager(context);
    this.budgetManager = new BudgetManager(context);
  }

  /**
   * 执行预算检查，必要时发送通知
   */
  async checkAndNotify(): Promise<void> {
    try {
      const now = new Date();
      const todayStr = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
      const yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;

      // 读取通知设置
      const pref = await preferences.getPreferences(this.context, PREF_NAME);
      const budgetAlertOn: boolean = pref.getSync('budget_alert_on', true) as boolean;
      const overspendAlertOn: boolean = pref.getSync('overspend_alert_on', true) as boolean;
      const threshold: number = pref.getSync('budget_alert_threshold', 80) as number;
      const lastThresholdDate: string = pref.getSync(LAST_THRESHOLD_KEY, '') as string;
      const lastOverspendDate: string = pref.getSync(LAST_OVERSPEND_KEY, '') as string;

      // 如果所有提醒都关闭，跳过
      if (!budgetAlertOn && !overspendAlertOn) {
        return;
      }

      // 获取本月预算和实际支出
      const totalBudget = await this.budgetManager.getTotalBudget(yearMonth);
      if (totalBudget <= 0) {
        return; // 未设置预算，无需提醒
      }

      const summary = await this.billManager.getMonthSummary(yearMonth);
      const expense = summary.expense;
      const percentage = Math.round((expense / totalBudget) * 100);

      // 1) 超支提醒（超过 100%）
      if (overspendAlertOn && percentage >= 100 && lastOverspendDate !== todayStr) {
        await this.sendOverspendNotification(expense, totalBudget);
        await pref.put(LAST_OVERSPEND_KEY, todayStr);
        await pref.flush();
      }

      // 2) 阈值提醒（达到设定阈值但未超支）
      if (budgetAlertOn && percentage >= threshold && percentage < 100 && lastThresholdDate !== todayStr) {
        await this.sendThresholdNotification(expense, totalBudget, percentage, threshold);
        await pref.put(LAST_THRESHOLD_KEY, todayStr);
        await pref.flush();
      }

      // 重置过期记录（过了当天就清零，让第二天可以再发）
      if (lastThresholdDate && lastThresholdDate !== todayStr && percentage < threshold) {
        await pref.put(LAST_THRESHOLD_KEY, '');
        await pref.flush();
      }
      if (lastOverspendDate && lastOverspendDate !== todayStr && percentage < 100) {
        await pref.put(LAST_OVERSPEND_KEY, '');
        await pref.flush();
      }
    } catch (_e) {
      // 静默失败 — 通知检查不应影响主流程
    }
  }

  /**
   * 快速检查：记账后立即判断是否超支（不防重复 — 即时反馈）
   */
  async checkAfterBillAdded(): Promise<void> {
    try {
      const now = new Date();
      const yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;

      const pref = await preferences.getPreferences(this.context, PREF_NAME);
      const overspendAlertOn: boolean = pref.getSync('overspend_alert_on', true) as boolean;
      if (!overspendAlertOn) return;

      const totalBudget = await this.budgetManager.getTotalBudget(yearMonth);
      if (totalBudget <= 0) return;

      const summary = await this.billManager.getMonthSummary(yearMonth);
      if (summary.expense > totalBudget) {
        await this.sendOverspendNotification(summary.expense, totalBudget);
      }
    } catch (_e) {
      // 静默失败
    }
  }

  // ==================== 通知发送 ====================

  private async sendOverspendNotification(expense: number, budget: number): Promise<void> {
    const over = (expense - budget).toFixed(0);
    const contentText = `本月已支出 ¥${expense.toFixed(0)}，超出预算 ¥${over}。建议查看账单并调整下月预算。`;

    await this.publishNotification(
      '⚠️ 月度预算已超支',
      contentText,
      'overspend'
    );
  }

  private async sendThresholdNotification(
    expense: number,
    budget: number,
    percentage: number,
    threshold: number
  ): Promise<void> {
    const remaining = (budget - expense).toFixed(0);
    const contentText = `已使用 ${percentage}%（阈值 ${threshold}%），剩余 ¥${remaining}。建议控制未来几天的开支。`;

    await this.publishNotification(
      `📊 预算使用已达 ${percentage}%`,
      contentText,
      'threshold'
    );
  }

  private async publishNotification(
    title: string,
    text: string,
    tag: string
  ): Promise<void> {
    try {
      // 检查通知权限
      const isEnabled = await notificationManager.isNotificationEnabled();
      if (!isEnabled) {
        return; // 用户未授权通知，跳过
      }

      const request: notificationManager.NotificationRequest = {
        id: this.hashCode(tag + new Date().toDateString()), // 同一天同tag产生相同ID，自然去重
        notificationSlotType: notificationManager.SlotType.CONTENT_INFORMATION,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: text
          }
        },
        isFloatingIcon: true,
        isOngoing: false
      };

      await notificationManager.publish(request);
    } catch (_e) {
      // 通知发送失败不影响主流程
    }
  }

  private hashCode(str: string): number {
    let hash = 0;
    for (let i = 0; i < str.length; i++) {
      const char = str.charCodeAt(i);
      hash = ((hash << 5) - hash) + char;
      hash = hash & hash; // Convert to 32bit integer
    }
    return Math.abs(hash);
  }
}
