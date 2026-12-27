/**
 * 鹿了么 - 窗口与安全区工具
 *
 * 对照 Spatialization 示例：监听窗口尺寸与避让区变化，把状态栏高度、导航条高度、
 * 是否启用「滚动隐藏底栏」写入 AppStorage，供页面通过 @StorageLink 实时响应。
 */
import { UIContext, window } from '@kit.ArkUI';

/** 状态栏高度（vp） */
export const KEY_STATUS_BAR_HEIGHT: string = 'luleme_status_bar_height';
/** 底部导航条高度（vp） */
export const KEY_NAVI_INDICATOR_HEIGHT: string = 'luleme_navi_indicator_height';
/** 是否在滚动时隐藏底部页签（接近方形的折叠屏/宽屏才启用） */
export const KEY_NEED_DYNAMIC_HIDE_BAR: string = 'luleme_need_dynamic_hide_bar';

export class WindowUtil {
  private static win: window.Window | null = null;
  private static uiContext: UIContext | null = null;
  private static onSizeChange: ((size: window.Size) => void) | null = null;
  private static onAvoidChange: ((options: window.AvoidAreaOptions) => void) | null = null;
  /** 竖屏接近方形（折叠屏展开等）的比例阈值，取自示例 */
  private static readonly ASPECT_SQUARE_PORTRAIT: number = 9 / 10.8;
  private static readonly ASPECT_LANDSCAPE_SQUARE: number = 9 / 7.2;

  static initialize(windowStage: window.WindowStage): void {
    try {
      const win = windowStage.getMainWindowSync();
      const ui = win.getUIContext();
      WindowUtil.win = win;
      WindowUtil.uiContext = ui;
      AppStorage.setOrCreate<number>(KEY_STATUS_BAR_HEIGHT, 0);
      AppStorage.setOrCreate<number>(KEY_NAVI_INDICATOR_HEIGHT, 0);
      AppStorage.setOrCreate<boolean>(KEY_NEED_DYNAMIC_HIDE_BAR, false);
      WindowUtil.refreshAvoidArea();
      const rect = win.getWindowProperties().windowRect;
      WindowUtil.updateSize(rect.width, rect.height);
      WindowUtil.onSizeChange = (size: window.Size) => {
        WindowUtil.updateSize(size.width, size.height);
      };
      WindowUtil.onAvoidChange = (options: window.AvoidAreaOptions) => {
        WindowUtil.handleAvoidAreaChange(options);
      };
      win.on('windowSizeChange', WindowUtil.onSizeChange);
      win.on('avoidAreaChange', WindowUtil.onAvoidChange);
    } catch (err) {
      console.error(`[WindowUtil] initialize failed: ${(err as Error).message}`);
    }
  }

  /** 读取当前避让区，更新状态栏与导航条高度 */
  private static refreshAvoidArea(): void {
    if (WindowUtil.win === null || WindowUtil.uiContext === null) {
      return;
    }
    try {
      const ui = WindowUtil.uiContext;
      const win = WindowUtil.win;
      const systemArea: window.AvoidArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const navArea: window.AvoidArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      AppStorage.setOrCreate<number>(KEY_STATUS_BAR_HEIGHT, ui.px2vp(systemArea.topRect.height));
      AppStorage.setOrCreate<number>(KEY_NAVI_INDICATOR_HEIGHT, ui.px2vp(navArea.bottomRect.height));
    } catch (err) {
      console.error(`[WindowUtil] refreshAvoidArea failed: ${(err as Error).message}`);
    }
  }

  private static handleAvoidAreaChange(options: window.AvoidAreaOptions): void {
    if (WindowUtil.uiContext === null) {
      return;
    }
    const ui = WindowUtil.uiContext;
    try {
      if (options.type === window.AvoidAreaType.TYPE_SYSTEM) {
        AppStorage.setOrCreate<number>(KEY_STATUS_BAR_HEIGHT, ui.px2vp(options.area.topRect.height));
      } else if (options.type === window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR) {
        AppStorage.setOrCreate<number>(KEY_NAVI_INDICATOR_HEIGHT, ui.px2vp(options.area.bottomRect.height));
      }
    } catch (err) {
      console.error(`[WindowUtil] handleAvoidAreaChange failed: ${(err as Error).message}`);
    }
  }

  private static updateSize(widthPx: number, heightPx: number): void {
    if (WindowUtil.uiContext === null) {
      return;
    }
    try {
      const ui = WindowUtil.uiContext;
      const width = ui.px2vp(widthPx);
      const height = ui.px2vp(heightPx);
      const ratio: number = height > 0 ? width / height : 0;
      const widthBreakpoint: WidthBreakpoint = ui.getWindowWidthBreakpoint();
      const needHide: boolean =
        (widthBreakpoint === WidthBreakpoint.WIDTH_SM && ratio > WindowUtil.ASPECT_SQUARE_PORTRAIT) ||
          (widthBreakpoint === WidthBreakpoint.WIDTH_MD && ratio > WindowUtil.ASPECT_LANDSCAPE_SQUARE);
      AppStorage.setOrCreate<boolean>(KEY_NEED_DYNAMIC_HIDE_BAR, needHide);
    } catch (err) {
      console.error(`[WindowUtil] updateSize failed: ${(err as Error).message}`);
    }
  }

  /** 页面销毁时注销监听，避免窗口引用泄漏 */
  static release(): void {
    try {
      if (WindowUtil.win !== null) {
        if (WindowUtil.onSizeChange !== null) {
          WindowUtil.win.off('windowSizeChange', WindowUtil.onSizeChange);
        }
        if (WindowUtil.onAvoidChange !== null) {
          WindowUtil.win.off('avoidAreaChange', WindowUtil.onAvoidChange);
        }
      }
    } catch (err) {
      console.error(`[WindowUtil] release failed: ${(err as Error).message}`);
    }
    WindowUtil.win = null;
    WindowUtil.uiContext = null;
    WindowUtil.onSizeChange = null;
    WindowUtil.onAvoidChange = null;
  }
}
