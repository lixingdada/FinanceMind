import { router } from '@kit.ArkUI';
import { IndexPage } from './Index';
import { ChartContent } from './ChartPage';
import { MineContent } from './MinePage';
import { AddBillSheet } from '../components/AddBillSheet';
import { EXPENSE_CATEGORIES, CategoryItem } from '../model/Category';
import { NotificationService } from '../service/NotificationService';

@Entry
@Component
struct MainTabPage {
  @State currentTab: number = 0;

  aboutToAppear(): void {
    AppStorage.setOrCreate<number>('billRefreshKey', 0);
  }

  onPageShow(): void {
    // Refresh bill data when returning from sub-pages
    AppStorage.set<number>('billRefreshKey', Date.now());
    // 每次回到前台检查预算，必要时推送通知
    const notifier = new NotificationService(getContext(this));
    notifier.checkAndNotify();
  }

  private addBillController: CustomDialogController = new CustomDialogController({
    builder: AddBillSheet({
      onComplete: () => {
        AppStorage.set<number>('billRefreshKey', Date.now());
      }
    }),
    alignment: DialogAlignment.Bottom,
    customStyle: true
  });

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.currentTab }) {
      TabContent() {
        IndexPage({
          onNavigateToAI: () => {
            router.pushUrl({ url: 'pages/AIPage' });
          },
          onNavigateToBills: () => {
            router.pushUrl({ url: 'pages/BillPage' });
          }
        })
      }
      .tabBar(this.TabBarBuilder('首页', 0))

      TabContent() {
        ChartContent()
      }
      .tabBar(this.TabBarBuilder('统计', 1))

      TabContent() {
        // 记账 tab - quick accounting page
        Column() {
          Text('快速记账')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333')
            .margin({ top: 60, bottom: 8 })

          Text('选择一种方式开始记录')
            .fontSize(14)
            .fontColor('#999')
            .margin({ bottom: 40 })

          Button() {
            Column() {
              Text('✏️')
                .fontSize(40)
                .margin({ bottom: 8 })
              Text('记一笔')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
            }
          }
          .width(140)
          .height(140)
          .borderRadius(70)
          .backgroundColor('#FF6B6B')
          .fontColor('#FFF')
          .shadow({ radius: 16, color: '#40FF6B6B', offsetY: 4 })
          .onClick(() => { this.addBillController.open(); })

          Blank().height(48)

          Text('常用分类')
            .fontSize(14)
            .fontColor('#999')
            .margin({ bottom: 12 })

          Grid() {
            ForEach(EXPENSE_CATEGORIES.slice(0, 4), (cat: CategoryItem) => {
              GridItem() {
                Column() {
                  Text(cat.icon)
                    .fontSize(24)
                    .margin({ bottom: 4 })
                  Text(cat.name)
                    .fontSize(12)
                    .fontColor('#666')
                }
                .width('100%')
                .padding(12)
                .borderRadius(12)
                .backgroundColor('#FFF')
                .onClick(() => {
                  this.addBillController.open();
                })
              }
            })
          }
          .columnsTemplate('1fr 1fr 1fr 1fr')
          .rowsGap(10)
          .columnsGap(10)
          .width('100%')
          .padding({ left: 16, right: 16 })

          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#F5F6FA')
      }
      .tabBar(this.TabBarBuilder('记账', 2))

      TabContent() {
        MineContent({
          onNavigateToExport: () => {
            router.pushUrl({ url: 'pages/ExportPage' });
          },
          onNavigateToNotification: () => {
            router.pushUrl({ url: 'pages/NotificationPage' });
          },
          onNavigateToCategory: () => {
            router.pushUrl({ url: 'pages/CategoryManagePage' });
          },
          onNavigateToAbout: () => {
            router.pushUrl({ url: 'pages/AboutPage' });
          }
        })
      }
      .tabBar(this.TabBarBuilder('我的', 3))
    }
    .barWidth('100%')
    .barHeight(56)
    .width('100%')
    .height('100%')
    .scrollable(false)
    .onChange((index: number) => {
      if (index === 2) {
        this.addBillController.open();
        return;
      }
      this.currentTab = index;
    })
  }

  @Builder
  TabBarBuilder(title: string, index: number) {
    Column() {
      if (index === 2) {
        Text('➕')
          .fontSize(22)
          .fontColor('#FF6B6B')
      } else {
        Text(title === '首页' ? '🏠' : title === '统计' ? '📊' : '👤')
          .fontSize(20)
      }
      Text(title)
        .fontSize(10)
        .fontColor(this.currentTab === index ? '#FF6B6B' : '#999')
        .margin({ top: 2 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      if (index === 2) {
        this.addBillController.open();
        return;
      }
      this.currentTab = index;
    })
  }
}
