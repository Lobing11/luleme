/**
 * 鹿了么 - 底部悬浮导航互动层
 *
 * 为什么单独抽组件：拖动时 indicatorX / 缩放 / 光晕会每帧变化，
 * 放在 Index 里会带着三个 Tab 页面一起重绘；独立组件只重算这条底栏。
 * HdsTabs 负责玻璃背板与页签槽位，本组件覆盖在槽位上绘制选中胶囊、图标与拖动交互。
 */
import { curves } from '@kit.ArkUI';
import {
  BAR_HEIGHT,
  BAR_INNER_PAD_X,
  BAR_INNER_PAD_Y,
  BAR_ITEM_HEIGHT,
  BAR_ITEM_WIDTH,
  BAR_WIDTH
} from '../common/DesignTokens';

interface TabBarEntry {
  label: string;
  icon: Resource;
}

const TAB_ENTRIES: TabBarEntry[] = [
  { label: '日历', icon: $r('sys.symbol.calendar') },
  { label: '统计', icon: $r('sys.symbol.square_grid_2x2') },
  { label: '设置', icon: $r('sys.symbol.gearshape') }
];

@Component
export struct BottomTabBar {
  /** 当前选中的页签（由 Index 在点击、滑动切页时同步） */
  @Prop @Watch('onCurrentTabChanged') currentTab: number = 0;
  /** 请求切换页签：由 Index 驱动 HdsTabs 与数据刷新；返回 false 表示暂不接受（连点冷却） */
  onSelect: (index: number) => boolean = () => true;

  /** 选中胶囊中心 X（相对内部槽位区域，vp） */
  @State indicatorX: number = BAR_ITEM_WIDTH / 2;
  @State isDragging: boolean = false;
  @State pillScaleX: number = 1;
  @State pillScaleY: number = 1;
  /** 拖动光晕强度 0~1 */
  @State glowAlpha: number = 0;

  private dragStartX: number = 0;
  private lastMoveX: number = 0;
  private lastMoveTime: number = 0;
  private flingVelocity: number = 0;
  private maxDragDist: number = 0;
  /** 本组件发起的切换目标：避免父组件回传 currentTab 时重复触发一次移动动画 */
  private pendingSelect: number = -1;

  aboutToAppear(): void {
    this.indicatorX = this.cellCenter(this.currentTab);
  }

  private cellCenter(index: number): number {
    return BAR_ITEM_WIDTH * index + BAR_ITEM_WIDTH / 2;
  }

  /** 胶囊中心最接近的页签索引（拖动中用于高亮预览与松手吸附） */
  private activeIndex(): number {
    const rawIndex: number = Math.round((this.indicatorX - BAR_ITEM_WIDTH / 2) / BAR_ITEM_WIDTH);
    return Math.max(0, Math.min(TAB_ENTRIES.length - 1, rawIndex));
  }

  private smoothStep(t: number): number {
    const x: number = Math.max(0, Math.min(1, t));
    return x * x * (3 - 2 * x);
  }

  /** 图标靠近胶囊时抬起/放大，用平滑衰减让经过的图标有连贯的光感反馈 */
  private deformRatio(index: number): number {
    const distance: number = Math.abs(this.indicatorX - this.cellCenter(index));
    const radius: number = BAR_ITEM_WIDTH * 0.9;
    return this.smoothStep(1 - distance / radius);
  }

  /** 跟手阶段：粘滞弹簧，胶囊略微滞后地追手指 */
  private followIndicator(x: number): void {
    this.getUIContext().animateTo({ curve: curves.responsiveSpringMotion(0.32, 0.6) }, () => {
      this.indicatorX = x;
    });
  }

  /** 松手吸附到最近页签中心 */
  private snapIndicatorTo(index: number): void {
    this.getUIContext().animateTo({ curve: curves.springMotion(0.32, 0.6) }, () => {
      this.indicatorX = this.cellCenter(index);
    });
  }

  /** 点击切换：阻尼更高、路径更平滑 */
  private glideIndicatorTo(index: number): void {
    this.getUIContext().animateTo({ curve: curves.springMotion(0.55, 0.82) }, () => {
      this.indicatorX = this.cellCenter(index);
    });
  }

  /** 拖动中按累计距离放大、按瞬时速度压扁/拉长，形成弹性形变 */
  private updatePillStretch(distance: number, velocity: number): void {
    const grow: number = Math.min(0.08, distance / (BAR_ITEM_WIDTH * 3));
    const scale: number = 1.06 + grow;
    const flatness: number = 0.08 * Math.min(1, Math.abs(velocity) / 1.4);
    this.getUIContext().animateTo({ curve: curves.responsiveSpringMotion(0.3, 0.65) }, () => {
      this.pillScaleX = scale * (1 + flatness);
      this.pillScaleY = scale * (1 - flatness);
    });
  }

  private resetPill(): void {
    this.getUIContext().animateTo({ curve: curves.springMotion(0.7, 0.78) }, () => {
      this.pillScaleX = 1;
      this.pillScaleY = 1;
      this.glowAlpha = 0;
    });
  }

  private handleDragStart(): void {
    this.isDragging = true;
    this.dragStartX = this.indicatorX;
    this.maxDragDist = 0;
    this.lastMoveX = this.indicatorX;
    this.lastMoveTime = Date.now();
    this.flingVelocity = 0;
    this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.75) }, () => {
      this.pillScaleX = 1.06;
      this.pillScaleY = 1.06;
      this.glowAlpha = 1;
    });
  }

  private handleDragUpdate(event: GestureEvent): void {
    if (!this.isDragging) {
      return;
    }
    let target: number = this.dragStartX + event.offsetX;
    const minCenter: number = this.cellCenter(0);
    const maxCenter: number = this.cellCenter(TAB_ENTRIES.length - 1);
    target = Math.max(minCenter, Math.min(maxCenter, target));
    this.followIndicator(target);

    const now: number = Date.now();
    const dt: number = now - this.lastMoveTime;
    if (dt > 0) {
      this.flingVelocity = (target - this.lastMoveX) / dt;
    }
    this.lastMoveX = target;
    this.lastMoveTime = now;
    const distance: number = Math.abs(target - this.dragStartX);
    this.maxDragDist = Math.max(this.maxDragDist, distance);
    this.updatePillStretch(this.maxDragDist, this.flingVelocity);
  }

  private handleDragEnd(): void {
    if (!this.isDragging) {
      return;
    }
    this.isDragging = false;
    const targetIndex: number = this.activeIndex();
    const changed: boolean = targetIndex !== this.currentTab;
    if (changed) {
      this.pendingSelect = targetIndex;
    }
    const accepted: boolean = this.onSelect(targetIndex);
    if (!accepted) {
      this.pendingSelect = -1;
    }
    // 被冷却拦下时回到当前页签，避免胶囊与页面状态脱节
    this.snapIndicatorTo(changed && !accepted ? this.currentTab : targetIndex);
    this.resetPill();
  }

  private handleDragCancel(): void {
    if (!this.isDragging) {
      return;
    }
    this.isDragging = false;
    this.snapIndicatorTo(this.currentTab);
    this.resetPill();
  }

  private onItemTap(index: number): void {
    if (this.isDragging || index === this.currentTab) {
      return;
    }
    this.pendingSelect = index;
    const accepted: boolean = this.onSelect(index);
    if (!accepted) {
      this.pendingSelect = -1;
      return;
    }
    this.glideIndicatorTo(index);
  }

  /** 父组件（点击、内容横向滑动、速记卡片）切换页签时同步胶囊位置 */
  private onCurrentTabChanged(): void {
    if (this.isDragging) {
      return;
    }
    const expected: number = this.pendingSelect;
    this.pendingSelect = -1;
    if (expected === this.currentTab) {
      return;
    }
    this.snapIndicatorTo(this.currentTab);
  }

  build() {
    Row() {
      Stack() {
        // 拖动光晕：主色胶囊形模糊层，只在拖动时淡入
        Column()
          .width(BAR_ITEM_WIDTH)
          .height(BAR_ITEM_HEIGHT)
          .borderRadius(BAR_ITEM_HEIGHT / 2)
          .backgroundColor($r('app.color.color_primary'))
          .opacity(this.glowAlpha * 0.5)
          .blur(16)
          .scale({ x: this.pillScaleX * 1.05, y: this.pillScaleY * 1.2 })
          .position({ x: this.indicatorX - BAR_ITEM_WIDTH / 2, y: 0 })
          .hitTestBehavior(HitTestMode.None)

        // 选中胶囊
        Column()
          .width(BAR_ITEM_WIDTH)
          .height(BAR_ITEM_HEIGHT)
          .borderRadius(BAR_ITEM_HEIGHT / 2)
          .backgroundColor($r('app.color.color_primary_soft'))
          .scale({ x: this.pillScaleX, y: this.pillScaleY })
          .position({ x: this.indicatorX - BAR_ITEM_WIDTH / 2, y: 0 })
          .hitTestBehavior(HitTestMode.None)

        // 图标与文字：选中项与经过的图标会亮起/微抬
        Row() {
          ForEach(TAB_ENTRIES, (item: TabBarEntry, index: number) => {
            Column({ space: 2 }) {
              SymbolGlyph(item.icon)
                .fontSize(20)
                .fontColor([this.activeIndex() === index ?
                  $r('app.color.color_primary') : $r('app.color.color_text_secondary')])
                .scale({
                  x: 1 + 0.08 * this.deformRatio(index),
                  y: 1 + 0.08 * this.deformRatio(index)
                })
                .translate({ y: -1.5 * this.deformRatio(index) })
              Text(item.label)
                .fontSize(11)
                .fontColor(this.activeIndex() === index ?
                  $r('app.color.color_primary') : $r('app.color.color_text_secondary'))
            }
            .layoutWeight(1)
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .onClick(() => {
              this.onItemTap(index);
            })
            .accessibilityText(item.label)
          }, (item: TabBarEntry) => item.label)
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .gesture(
        PanGesture({ direction: PanDirection.Horizontal })
          .onActionStart(() => {
            this.handleDragStart();
          })
          .onActionUpdate((event: GestureEvent) => {
            this.handleDragUpdate(event);
          })
          .onActionEnd(() => {
            this.handleDragEnd();
          })
          .onActionCancel(() => {
            this.handleDragCancel();
          })
      )
    }
    .width(BAR_WIDTH)
    .height(BAR_HEIGHT)
    .padding({
      left: BAR_INNER_PAD_X,
      right: BAR_INNER_PAD_X,
      top: BAR_INNER_PAD_Y,
      bottom: BAR_INNER_PAD_Y
    })
  }
}
