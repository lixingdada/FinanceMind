import { router } from '@kit.ArkUI';
import { IndexPage } from './Index';
import { ChartContent } from './ChartPage';
import { MineContent } from './MinePage';
import { AddBillSheet } from '../components/AddBillSheet';
import { EXPENSE_CATEGORIES, CategoryItem } from '../model/Category';
import { NotificationService } from '../service/NotificationService';
import {
  COLOR_PRIMARY, COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_BODY, SPACING_PAGE_HORIZONTAL, RADIUS_CARD, SHADOW_BIG_BUTTON,
  FONT_BODY, FONT_LABEL
} from '../common/Theme';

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
            .fontColor(COLOR_TEXT_DARK)
            .margin({ top: 60, bottom: 8 })

          Text('选择一种方式开始记录')
            .fontSize(FONT_BODY)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ bottom: 40 })

          Button() {
            Column() {
              Text('✏️')
                .fontSize(40)
                .margin({ bottom: 8 })
              Text('记一笔')
                .fontSize(FONT_BODY)
                .fontWeight(FontWeight.Medium)
            }
          }
          .width(140)
          .height(140)
          .borderRadius(70)
          .backgroundColor(COLOR_PRIMARY)
          .fontColor('#FFF')
          .shadow(SHADOW_BIG_BUTTON)
          .onClick(() => { this.addBillController.open(); })

          Blank().height(48)

          Text('常用分类')
            .fontSize(FONT_BODY)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ bottom: 12 })

          Grid() {
            ForEach(EXPENSE_CATEGORIES.slice(0, 4), (cat: CategoryItem) => {
              GridItem() {
                Column() {
                  Text(cat.icon)
                    .fontSize(24)
                    .margin({ bottom: 4 })
                  Text(cat.name)
                    .fontSize(FONT_LABEL)
                    .fontColor(COLOR_TEXT_BODY)
                }
                .width('100%')
                .padding(12)
                .borderRadius(RADIUS_CARD)
                .backgroundColor(COLOR_CARD_BG)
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
        .backgroundColor(COLOR_BG)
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
          .fontColor(COLOR_PRIMARY)
      } else {
        Text(title === '首页' ? '🏠' : title === '统计' ? '📊' : '👤')
          .fontSize(20)
      }
      Text(title)
        .fontSize(10)
        .fontColor(this.currentTab === index ? COLOR_PRIMARY : COLOR_TEXT_SECONDARY)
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
