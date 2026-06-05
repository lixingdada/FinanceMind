import { router } from '@kit.ArkUI';
import { BillManager } from '../manager/BillManager';
import { Bill, BillType } from '../model/Bill';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';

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
      const filesDir = context.filesDir;
      const fileName = `FinanceMind_export_${yearMonth}.csv`;
      const filePath = filesDir + '/' + fileName;

      const file = fileIo.openSync(filePath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
      fileIo.writeSync(file.fd, csv);
      fileIo.closeSync(file);

      this.exportResult = `导出成功！\n\n文件：${fileName}\n条数：${bills.length} 条\n路径：${filesDir}`;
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
          .fontSize(13)
          .height(32)
          .borderRadius(16)
          .backgroundColor('#F0F0F0')
          .fontColor('#333')
          .padding({ left: 12, right: 12 })
          .onClick(() => { router.back(); })
        Text('数据导出')
          .fontSize(18).fontWeight(FontWeight.Bold)
          .layoutWeight(1).textAlign(TextAlign.Center)
        // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
        Row().width(63)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

      // Export options
      Column() {
        Text('选择导出范围')
          .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#333')
          .width('100%').margin({ bottom: 12 })

        Row() {
          Button('本月账单')
            .fontSize(14).height(36).layoutWeight(1).borderRadius(18)
            .backgroundColor(this.exportMode === 0 ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.exportMode === 0 ? '#FFF' : '#666')
            .onClick(() => { this.exportMode = 0; })
          Button('近3个月')
            .fontSize(14).height(36).layoutWeight(1).borderRadius(18)
            .backgroundColor(this.exportMode === 2 ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.exportMode === 2 ? '#FFF' : '#666')
            .margin({ left: 8 })
            .onClick(() => { this.exportMode = 2; })
          Button('全部')
            .fontSize(14).height(36).layoutWeight(1).borderRadius(18)
            .backgroundColor(this.exportMode === 1 ? '#FF6B6B' : '#F0F0F0')
            .fontColor(this.exportMode === 1 ? '#FFF' : '#666')
            .margin({ left: 8 })
            .onClick(() => { this.exportMode = 1; })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .borderRadius(16)
      .backgroundColor('#FFF')
      .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
      .margin({ left: 16, right: 16, top: 12, bottom: 16 })

      // Info card
      Column() {
        Text('📋 CSV 格式说明')
          .fontSize(14).fontWeight(FontWeight.Bold).fontColor('#333')
          .margin({ bottom: 8 })
        Text('导出文件包含以下列：\nID、类型（收入/支出）、金额、分类、备注、日期、创建时间\n\n编码：UTF-8，可用 Excel / WPS / Numbers 打开')
          .fontSize(12).fontColor('#999').lineHeight(20)
      }
      .width('100%')
      .padding(16)
      .borderRadius(16)
      .backgroundColor('#FFF')
      .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
      .margin({ left: 16, right: 16, bottom: 16 })

      // Export button
      Button(this.isExporting ? '导出中...' : '开始导出')
        .fontSize(16)
        .width('90%')
        .height(48)
        .borderRadius(24)
        .backgroundColor(this.isExporting ? '#CCC' : '#FF6B6B')
        .fontColor('#FFF')
        .onClick(() => { if (!this.isExporting) { this.doExport(); } })

      // Result dialog
      if (this.resultVisible) {
        Column() {
          Text(this.exportResult)
            .fontSize(13)
            .fontColor('#333')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('#F0F0F0')
            .width('90%')
            .textAlign(TextAlign.Center)
        }
        .margin({ top: 20 })
      }

      Blank()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6FA')
  }
}
