import { router } from '@kit.ArkUI';
import {
  COLOR_BG, COLOR_CARD_BG, COLOR_TEXT_DARK, COLOR_TEXT_SECONDARY, COLOR_TEXT_BODY,
  COLOR_DIVIDER, SPACING_PAGE_HORIZONTAL, SPACING_CARD_PADDING, RADIUS_CARD,
  RADIUS_TAG, RADIUS_SMALL_BTN, SHADOW_CARD, FONT_TITLE, FONT_BODY, FONT_SUBTITLE, FONT_LABEL
} from '../common/Theme';

@Entry
@Component
struct AboutPage {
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
        Text('关于')
          .fontSize(FONT_TITLE).fontWeight(FontWeight.Bold)
          .layoutWeight(1).textAlign(TextAlign.Center)
        // 右侧占位，与左侧返回按钮等宽，保证标题在整行居中
        Row().width(63)
      }
      .width('100%')
      .padding({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: SPACING_CARD_PADDING, bottom: 8 })

      // Scrollable content
      Scroll() {
        Column() {
          // App info card
          Column() {
            // Icon area
            Column() {
              Text('💰')
                .fontSize(64)
                .margin({ bottom: 12 })

              Text('FinanceMind')
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_DARK)
                .margin({ bottom: 6 })

              Text('v1.0.0')
                .fontSize(FONT_BODY)
                .fontColor(COLOR_TEXT_SECONDARY)
                .padding({ left: 12, right: 12, top: 4, bottom: 4 })
                .borderRadius(RADIUS_TAG)
                .backgroundColor(COLOR_DIVIDER)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .padding({ top: 30, bottom: 24 })

            Divider()
              .width('90%')
              .height(0.5)
              .color(COLOR_DIVIDER)

            // Description
            Column() {
              Text('AI 智能财务分析师')
                .fontSize(FONT_BODY)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_DARK)
                .margin({ bottom: 12 })

              Text('FinanceMind 是一款基于 AI 的个人财务管理应用。\n\n帮助您轻松记录每一笔收支，通过可视化图表直观了解消费结构，并借助 AI 分析获得个性化的财务建议。\n\n让财务管理变得简单、智能。')
                .fontSize(FONT_BODY)
                .fontColor(COLOR_TEXT_BODY)
                .lineHeight(22)
                .width('100%')
            }
            .width('100%')
            .padding(20)
            .alignItems(HorizontalAlign.Start)

            Divider()
              .width('90%')
              .height(0.5)
              .color(COLOR_DIVIDER)

            // Feature list
            Column() {
              this.FeatureItem('📝', '智能记账', '快速记录收支，分类管理')
              this.FeatureItem('📊', '可视化图表', '环形图、折线图、柱状图多维度分析')
              this.FeatureItem('🤖', 'AI 对话分析', '智谱 GLM 驱动的智能财务建议')
              this.FeatureItem('💰', '预算管理', '设置月度预算，实时追踪进度')
              this.FeatureItem('🔔', '智能提醒', '超预算预警，消费异常提示')
            }
            .width('100%')
            .padding(SPACING_CARD_PADDING)

            Divider()
              .width('90%')
              .height(0.5)
              .color(COLOR_DIVIDER)

            // Tech info
            Column() {
              Text('技术信息')
                .fontSize(FONT_SUBTITLE)
                .fontColor(COLOR_TEXT_SECONDARY)
                .margin({ bottom: 8 })

              Text('开发框架：ArkTS\n操作系统：HarmonyOS 5.0\n数据库：RelationalStore\nAI 引擎：智谱 GLM-4-Flash')
                .fontSize(FONT_LABEL)
                .fontColor(COLOR_TEXT_SECONDARY)
                .lineHeight(20)
                .textAlign(TextAlign.Center)
            }
            .width('100%')
            .padding(SPACING_CARD_PADDING)
          }
          .width('100%')
          .borderRadius(RADIUS_CARD)
          .backgroundColor(COLOR_CARD_BG)
          .shadow(SHADOW_CARD)
          .margin({ left: SPACING_PAGE_HORIZONTAL, right: SPACING_PAGE_HORIZONTAL, top: 12 })
        }
        .width('100%')
        .padding({ bottom: 20 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)

      Text('Made with ❤ by FinanceMind Team')
        .fontSize(FONT_LABEL)
        .fontColor('#DDD')
        .margin({ bottom: 30 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }

  @Builder
  FeatureItem(icon: string, title: string, desc: string) {
    Row() {
      Text(icon).fontSize(22).margin({ right: 12 })
      Column() {
        Text(title).fontSize(FONT_BODY).fontColor(COLOR_TEXT_DARK)
        Text(desc).fontSize(FONT_LABEL).fontColor(COLOR_TEXT_SECONDARY).margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }
}
