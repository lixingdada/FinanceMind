/**
 * FinanceMind 全局主题常量
 * 所有页面和组件统一引用此文件中的设计 Token，确保视觉一致
 */

// ========== 颜色 ==========
export const COLOR_PRIMARY = '#FF6B6B'
export const COLOR_PRIMARY_LIGHT = '#1AFF6B6B'  // ~10% opacity
export const COLOR_PRIMARY_SHADOW = '#30FF6B6B' // ~19% opacity (gradient card shadow)
export const COLOR_PRIMARY_SHADOW_STRONG = '#40FF6B6B' // ~25% opacity (big button shadow)
export const COLOR_GRADIENT_END = '#FF8E53'
export const COLOR_BG = '#F5F7FA'
export const COLOR_CARD_BG = '#FFFFFF'
export const COLOR_TEXT_DARK = '#333333'
export const COLOR_TEXT_BODY = '#666666'
export const COLOR_TEXT_SECONDARY = '#999999'
export const COLOR_TEXT_PLACEHOLDER = '#CCCCCC'
export const COLOR_TEXT_MUTED = '#BBBBBB'
export const COLOR_DIVIDER = '#F0F0F0'
export const COLOR_FILTER_BG = '#F5F5F5'
export const COLOR_INCOME = '#2ECC71'
export const COLOR_INCOME_LIGHT = '#F5FFF5'
export const COLOR_INCOME_ALT = '#2ED573'
export const COLOR_DANGER = '#FF4757'
export const COLOR_INPUT_BG = '#F8F8F8'
export const COLOR_AI_BG = '#F0F2F5'
export const COLOR_ICON_BG = '#F5F6FA'
export const COLOR_TOAST_BG = '#40000000'
export const COLOR_BALANCE_LIGHT = '#F5F5FF'
export const COLOR_EXPENSE_LIGHT = '#FFF5F5'
export const COLOR_DRAG_HANDLE = '#E0E0E0'

// ========== 间距 ==========
export const SPACING_PAGE_HORIZONTAL = 16
export const SPACING_CARD_PADDING = 16
export const SPACING_CARD_MARGIN_BOTTOM = 12
export const SPACING_SECTION_TITLE_LEFT = 20

// ========== 圆角 ==========
export const RADIUS_CARD = 16
export const RADIUS_BUTTON = 24
export const RADIUS_TAG = 20
export const RADIUS_SMALL_BTN = 18
export const RADIUS_CIRCLE = 70

// ========== 字号 ==========
export const FONT_TITLE = 18
export const FONT_BODY = 15
export const FONT_SUBTITLE = 13
export const FONT_LABEL = 12

// ========== 阴影类型 ==========
export interface ShadowStyle {
  radius: number;
  color: string;
  offsetY: number;
}

// ========== 阴影 ==========
export const SHADOW_CARD: ShadowStyle = { radius: 8, color: 'rgba(0,0,0,0.06)', offsetY: 2 }
export const SHADOW_GRADIENT: ShadowStyle = { radius: 12, color: '#30FF6B6B', offsetY: 4 }
export const SHADOW_BIG_BUTTON: ShadowStyle = { radius: 16, color: '#40FF6B6B', offsetY: 4 }

// ========== 列表/图标尺寸 ==========
export const LIST_ITEM_HEIGHT = 56
export const BILL_ITEM_HEIGHT = 72
export const ICON_SMALL = 36
export const ICON_MEDIUM = 44
export const ICON_LARGE = 60
