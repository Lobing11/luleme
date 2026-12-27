/**
 * 鹿了么 - 沉浸光感 UI Material 工具
 *
 * 对照 Spatialization 沉浸光感示例：优先使用 HarmonyOS 26 的 uiMaterial.ImmersiveMaterial，
 * 让按钮/菜单/弹层获得系统级沉浸材质与按压流光；设备不支持或系统低于 26 时，
 * 自动降级为原有背景色 / 模糊样式。
 */
import { CommonModifier, uiMaterial } from '@kit.ArkUI';
import { deviceInfo } from '@kit.BasicServicesKit';
import { hdsMaterial } from '@kit.UIDesignKit';

/** 交互材质厚度（与 uiMaterial.ImmersiveStyle 一一对应） */
export enum CustomImmersiveStyle {
  ULTRA_THIN = 0,
  THIN = 1,
  REGULAR = 2,
  THICK = 3,
  ULTRA_THICK = 4
}

export interface MaterialModifierOptions {
  modifier: CommonModifier;
  style: CustomImmersiveStyle;
  /** 调用方是否允许使用 UI Material（例如不希望被覆盖的组件传 false） */
  canUseUIMaterial: boolean;
  /** 降级时的背景色 */
  backgroundColor?: ResourceColor;
  /** 材质着色（不传则不加纯色叠层） */
  materialColor?: ResourceColor;
  /** 降级时的模糊样式 */
  backgroundBlurStyle?: BlurStyle;
}

interface MaterialOptions<T> extends ThisType<T> {
  systemMaterial?: SystemUiMaterial;
}

function mapImmersiveStyle(style: CustomImmersiveStyle): uiMaterial.ImmersiveStyle {
  switch (style) {
    case CustomImmersiveStyle.ULTRA_THIN:
      return uiMaterial.ImmersiveStyle.ULTRA_THIN;
    case CustomImmersiveStyle.THIN:
      return uiMaterial.ImmersiveStyle.THIN;
    case CustomImmersiveStyle.REGULAR:
      return uiMaterial.ImmersiveStyle.REGULAR;
    case CustomImmersiveStyle.THICK:
      return uiMaterial.ImmersiveStyle.THICK;
    case CustomImmersiveStyle.ULTRA_THICK:
      return uiMaterial.ImmersiveStyle.ULTRA_THICK;
    default:
      return uiMaterial.ImmersiveStyle.REGULAR;
  }
}

export class MaterialUtil {
  /** 当前设备是否可启用 UI Material（API 26+，且系统支持沉浸材质） */
  static canUseUIMaterial(): boolean {
    if (!deviceInfo.apiAvailable('26.0.0')) {
      return false;
    }
    try {
      return hdsMaterial.getSystemMaterialTypes().length > 0 && uiMaterial.isImmersiveMaterialSupported();
    } catch (err) {
      return false;
    }
  }

  /** 给任意组件挂 systemMaterial（降级：背景色 + 模糊） */
  static getMaterialModifier(options: MaterialModifierOptions): CommonModifier {
    if (options.canUseUIMaterial && MaterialUtil.canUseUIMaterial()) {
      const materialOptions: uiMaterial.ImmersiveOptions = {
        style: mapImmersiveStyle(options.style),
        interactive: true,
        lightEffect: { color: undefined }
      };
      if (options.materialColor) {
        materialOptions.materialColor = options.materialColor;
      }
      options.modifier.systemMaterial(new uiMaterial.ImmersiveMaterial(materialOptions));
    } else {
      if (options.backgroundColor) {
        options.modifier.backgroundColor(options.backgroundColor);
      }
      if (options.backgroundBlurStyle) {
        options.modifier.backgroundBlurStyle(options.backgroundBlurStyle);
      }
    }
    return options.modifier;
  }

  /** 给 openMenu / bindSheet / openCustomDialog 等 options 挂 systemMaterial */
  static getMaterialOptions<T>(option: T, style: CustomImmersiveStyle = CustomImmersiveStyle.THICK): MaterialOptions<T> | T {
    if (MaterialUtil.canUseUIMaterial()) {
      const materialOptions = option as MaterialOptions<T>;
      materialOptions.systemMaterial = new uiMaterial.ImmersiveMaterial({
        style: mapImmersiveStyle(style),
        interactive: true,
        lightEffect: { color: undefined }
      });
      return materialOptions;
    }
    return option;
  }
}
