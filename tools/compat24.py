from pathlib import Path
p=Path('entry/src/main/ets/common/MaterialUtil.ets')
if '6.1.1(24)' not in Path('build-profile.json5').read_text('utf8'): raise SystemExit('Run only in the API 24 build copy')
s=p.read_text('utf8')
s=s[:s.index('interface MaterialOptions')].replace('CommonModifier, uiMaterial','CommonModifier')
s+="""
export class MaterialUtil {
 static canUseUIMaterial():boolean { return false; }
 static getMaterialModifier(options:MaterialModifierOptions):CommonModifier {
   if(options.backgroundColor) options.modifier.backgroundColor(options.backgroundColor);
   if(options.backgroundBlurStyle) options.modifier.backgroundBlurStyle(options.backgroundBlurStyle);
   return options.modifier;
 }
 static getMaterialOptions<T>(option:T, style:CustomImmersiveStyle=CustomImmersiveStyle.THICK):T{return option;}
}
"""
p.write_text(s,'utf8')
