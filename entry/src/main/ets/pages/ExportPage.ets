import { router } from '@kit.ArkUI';
import { BillManager } from '../manager/BillManager';
import { Bill, BillType } from '../model/Bill';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import {
  COLOR_PRIMARY, COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_BODY, COLOR_TEXT_PLACEHOLDER, COLOR_DIVIDER, SPACING_PAGE_HORIZONTAL,
  SPACING_CARD_PADDING, RADIUS_CARD, RADIUS_BUTTON, RADIUS_SMALL_BTN, SHADOW_CARD,
  FONT_TITLE, FONT_BODY, FONT_SUBTITLE, FONT_LABEL
} from '../common/Theme';

@Entry
@Component
struct ExportPage {
  @State exportMode: number = 0; // 0=本月, 1=全部, 2=近3月
  @State isExporting: boolean = false;
  @State exportResult: string = '';
  @State resultVisible: boolean = false;
  private billManager: BillManager = new BillManager(getContext(this));

  getExportDesc(): string {
    if (this.exportMode === 0) {
      return '导出当前月份账单';
    } else if (this.exportMode === 1) {
      return '导出全部历史账单';
    } else {
      return '导出近3个月账单';
    }
  }

  private async writeCsv(path: string, csv: string): Promise<void> {
    const file: fileIo.File = await fileIo.open(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
    try {
      await fileIo.write(file.fd, csv);
    } finally {
      await fileIo.close(file);
    }
  }

  async doExport(): Promise<void> {
    this.isExporting = true;
    this.resultVisible = false;

    let bills: Bill[] = [];
    const now = new Date();
    const yearMonth = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;

    if (this.exportMode === 0) {
      bills = await this.billManager.getBillsByMonth(yearMonth);
    } else if (this.exportMode === 2) {
      for (let i = 2; i >= 0; i--) {
        const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
        const ym = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
        const monthBills = await this.billManager.getBillsByMonth(ym);
        bills = bills.concat(monthBills);
      }
    } else {
      for (let i = 11; i >= 0; i--) {
        const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
        const ym = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
        const monthBills = await this.billManager.getBillsByMonth(ym);
        bills = bills.concat(monthBills);
      }
    }

    if (bills.length === 0) {
      this.exportResult = '没有可导出的账单数据';
      this.resultVisible = true;
      this.isExporting = false;
      return;
    }

    // Build CSV
    const header = 'id,类型,金额,分类,备注,日期,创建时间';
    const rows: string[] = bills.map((b: Bill) => {
      const typeStr = b.type === BillType.INCOME ? '收入' : '支出';
      return `${b.id},${typeStr},${b.amount},${b.category},${b.remark},${b.date},${b.createTime}`;
    });
    const csv = header + '\n' + rows.join('\n');

    try {
      const context = getContext(this) as common.UIAbilityContext;
      const fileName = `FinanceMind_export_${yearMonth}.csv`;

      // Try public Downloads directory first (visible in File Manager)
      const downloadPath = `/storage/Users/currentUser/Download/${fileName}`;
      let actualPath = '';

      try {
        await this.writeCsv(downloadPath, csv);
        actualPath = downloadPath;
      } catch (_accessError) {
        // Fallback to app sandbox
        const filesDir = context.filesDir;
        const filePath = filesDir + '/' + fileName;
        await this.writeCsv(filePath, csv);
        actualPath = filePath;
      }

      this.exportResult = `导出成功！\n\n文件：${fileName}\n条数：${bills.length} 条\n位置：${actualPath}`;
    } catch (e) {
      this.exportResult = '导出失败：' + (e instanceof Error ? e.message : '未知错误');
    }
    this.resultVisible = true;
    this.isExporting = false;
  }

  build() {
    Column() {
      // Header
      Row() {
        Button('返回')
          .fontSize(FONT_SUBTITLE)
          .height(32)
          .borderRadius(RADIUS_SMALL_BTN)
          .backgroundColor(COLOR_DIVIDER)
          .fontColor(COLOR_TEXT_DARK)
          .padding({ left: 12, right: 12 })
          .onClick(() => { router.back(); })
        Text('数据导出')
          .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold)
          .layoutWeight(1).textAlign(TextAlign.Center)
        // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
        Row().width(63)
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: SPACING_CARD_PADDING, bottom: 8 })

      // Export options
      Column() {
        Text('选择导出范围')
          .fontSize(FONT_BODY).fontWeight(FontWeight.Bold).fontColor(COLOR_TEXT_DARK)
          .width('100%').margin({ bottom: 12 })

        Row() {
          Button('本月账单')
            .fontSize(FONT_BODY).height(36).layoutWeight(1).borderRadius(RADIUS_BUTTON)
            .backgroundColor(this.exportMode === 0 ? COLOR_PRIMARY : COLOR_DIVIDER)
            .fontColor(this.exportMode === 0 ? '#FFF' : COLOR_TEXT_BODY)
            .onClick(() => { this.exportMode = 0; })
          Button('近3个月')
            .fontSize(FONT_BODY).height(36).layoutWeight(1).borderRadius(RADIUS_BUTTON)
            .backgroundColor(this.exportMode === 2 ? COLOR_PRIMARY : COLOR_DIVIDER)
            .fontColor(this.exportMode === 2 ? '#FFF' : COLOR_TEXT_BODY)
            .margin({ left: 8 })
            .onClick(() => { this.exportMode = 2; })
          Button('全部')
            .fontSize(FONT_BODY).height(36).layoutWeight(1).borderRadius(RADIUS_BUTTON)
            .backgroundColor(this.exportMode === 1 ? COLOR_PRIMARY : COLOR_DIVIDER)
            .fontColor(this.exportMode === 1 ? '#FFF' : COLOR_TEXT_BODY)
            .margin({ left: 8 })
            .onClick(() => { this.exportMode = 1; })
        }
        .width('100%')
      }
      .width('100%')
      .padding(SPACING_CARD_PADDING)
      .borderRadius(RADIUS_CARD)
      .backgroundColor(COLOR_CARD_BG)
      .shadow(SHADOW_CARD)
      .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 12, bottom: SPACING_CARD_PADDING })

      // Info card
      Column() {
        Text('📋 CSV 格式说明')
          .fontSize(FONT_BODY).fontWeight(FontWeight.Bold).fontColor(COLOR_TEXT_DARK)
          .margin({ bottom: 8 })
        Text('导出文件包含以下列：\nID、类型（收入/支出）、金额、分类、备注、日期、创建时间\n\n编码：UTF-8，可用 Excel / WPS / Numbers 打开')
          .fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY).lineHeight(20)
      }
      .width('100%')
      .padding(SPACING_CARD_PADDING)
      .borderRadius(RADIUS_CARD)
      .backgroundColor(COLOR_CARD_BG)
      .shadow(SHADOW_CARD)
      .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, bottom: SPACING_CARD_PADDING })

      // Export button
      Button(this.isExporting ? '导出中...' : '开始导出')
        .fontSize(FONT_BODY)
        .width('90%')
        .height(48)
        .borderRadius(RADIUS_BUTTON)
        .backgroundColor(this.isExporting ? COLOR_TEXT_PLACEHOLDER : COLOR_PRIMARY)
        .fontColor('#FFF')
        .onClick(() => { if (!this.isExporting) { this.doExport(); } })

      // Result dialog
      if (this.resultVisible) {
        Column() {
          Text(this.exportResult)
            .fontSize(FONT_SUBTITLE)
            .fontColor(COLOR_TEXT_DARK)
            .padding(SPACING_CARD_PADDING)
            .borderRadius(RADIUS_CARD)
            .backgroundColor(COLOR_DIVIDER)
            .width('90%')
            .textAlign(TextAlign.Center)
        }
        .margin({ top: 20 })
      }

      Blank()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
