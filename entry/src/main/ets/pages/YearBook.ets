import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { picker, fileIo } from '@kit.CoreFileKit';
import { Record } from '../model/RecordModel';
import { annualReport, Chapter } from '../logic/AnnualReport';

@Component
export struct YearBook {
  records: Record[] = [];
  close: () => void = () => {};
  @State year: number = new Date().getFullYear();
  @State years: number[] = [];
  @State pages: Chapter[] = [];
  @State current: number = 0;
  @State reveal: boolean = false;
  @State saving: boolean = false;
  private controller: SwiperController = new SwiperController();

  aboutToAppear(): void {
    const available = new Set<number>();
    available.add(this.year);
    this.records.forEach((r: Record) => available.add(new Date(r.timestamp).getFullYear()));
    this.years = Array.from(available).sort((a: number, b: number) => b - a);
    this.pages = annualReport(this.records, this.year);
  }

  private choose(y: number): void {
    if (this.saving || this.year === y) return;
    this.reveal = false;
    this.year = y;
    this.current = 0;
    this.pages = annualReport(this.records, y);
    this.controller.changeIndex(0, false);
  }

  private async save(): Promise<void> {
    if (this.saving) return;
    this.saving = true;
    try {
      const ui = this.getUIContext();
      const snapshot = await ui.getComponentSnapshot().get('yearPortrait', { scale: 2, waitUntilRenderFinished: true });
      let packer: image.ImagePacker | null = null;
      let data: ArrayBuffer;
      try {
        packer = image.createImagePacker();
        data = await packer.packToData(snapshot, { format: 'image/png', quality: 100 });
      } finally {
        try {
          await snapshot.release();
        } catch (err) {
          // 释放失败不覆盖主流程错误
        }
        if (packer !== null) {
          try {
            await packer.release();
          } catch (err) {
            // 释放失败不覆盖主流程错误
          }
        }
      }
      const target = new picker.DocumentViewPicker(ui.getHostContext() as common.UIAbilityContext);
      const uris = await target.save({ newFileNames: ['林间-' + this.year + '.png'] });
      if (!uris.length) return;
      const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        let offset = 0;
        while (offset < data.byteLength) {
          const bytes = await fileIo.write(file.fd, data.slice(offset));
          if (bytes <= 0) throw new Error('Incomplete image');
          offset += bytes;
        }
      } finally {
        fileIo.closeSync(file);
      }
      ui.getPromptAction().showToast({ message: '纪念图已保存' });
    } catch (err) {
      this.getUIContext().getPromptAction().showToast({ message: '未能保存纪念图' });
    } finally {
      this.saving = false;
    }
  }

  @Builder
  graph(page: Chapter) {
    Row({ space: 3 }) {
      ForEach(page.counts, (value: number, index: number) => {
        Column({ space: 6 }) {
          Blank()
          Column().width('82%').height(3 + 76 * value / Math.max(1, ...page.counts))
            .borderRadius(6).backgroundColor(value === Math.max(...page.counts) ? $r('app.color.color_yb_bar_highlight') : $r('app.color.color_yb_bar'))
          Text(page.counts.length === 24 ? (index % 6 === 0 ? String(index) : '') :
            page.labels[index].replace('星期', '').replace(' 月', ''))
            .fontSize(11).fontColor($r('app.color.color_yb_axis')).height(18).maxLines(1)
        }.layoutWeight(1).height(110)
      }, (v: number, index: number) => String(index))
    }.width('100%').alignItems(VerticalAlign.Bottom).margin({ top: 18 })
  }

  @Builder
  portrait(page: Chapter) {
    Stack() {
      Image($r('app.media.starlake')).width('100%').height('100%').objectFit(ImageFit.Cover)
      Column({ space: 15 }) {
        Text(this.year + '    /    林间日记').fontSize(14).fontColor($r('app.color.color_yb_caption'))
        Text(page.title).fontSize(32).fontWeight(FontWeight.Bold).fontColor($r('app.color.color_yb_title'))
        Text(this.reveal ? page.detail : '愿下一程，你更了解自己。').fontSize(15).fontColor($r('app.color.color_yb_body'))
      }.width('100%').padding({ top: 40 }).height('100%').backgroundColor($r('app.color.color_yb_overlay_soft'))
    }.width('100%').height(320).borderRadius(24).clip(true).id('yearPortrait')
    Row() {
      Text('在图片中显示次数与天数').fontColor($r('app.color.color_yb_body')).fontSize(14)
      Blank()
      Toggle({ type: ToggleType.Switch, isOn: this.reveal }).enabled(!this.saving)
        .onChange((v: boolean) => { this.reveal = v; })
    }.width('100%').margin({ top: 12 })
    Button(this.saving ? '保存中…' : '保存这张纪念图').enabled(!this.saving)
      .backgroundColor($r('app.color.color_yb_button_bg')).fontColor($r('app.color.color_yb_button_text')).width('100%').onClick(() => { this.save(); })
  }

  @Builder
  leaf(page: Chapter, index: number) {
    Scroll() {
      Column({ space: 16 }) {
        Text('第 ' + (index + 1) + ' 章   /   ' + page.name).fontColor($r('app.color.color_yb_chapter')).fontSize(15)
        if (index === 10) {
          this.portrait(page)
        } else {
          Text(page.title).fontColor($r('app.color.color_yb_heading')).fontSize(38).fontWeight(FontWeight.Bold)
          Text(page.detail).fontColor($r('app.color.color_yb_text')).fontSize(16).lineHeight(26)
          if (page.counts.length) {
            this.graph(page)
          }
        }
      }.alignItems(HorizontalAlign.Start).width('100%').padding({ top: index >= 9 ? 10 : 60, bottom: 24 })
    }.width('100%').height('100%').align(Alignment.TopStart)
  }

  build() {
    NavDestination() {
      Stack() {
        Image($r('app.media.starlake')).width('100%').height('100%').objectFit(ImageFit.Cover)
        Column({ space: 14 }) {
          Row() {
            Scroll() {
              Row({ space: 8 }) {
                ForEach(this.years, (y: number) => {
                  Button(String(y)).fontSize(15).height(36).fontColor(this.year === y ? $r('app.color.color_yb_dark_text') : $r('app.color.color_yb_year_text'))
                    .backgroundColor(this.year === y ? $r('app.color.color_yb_year_active_bg') : $r('app.color.color_yb_year_bg'))
                    .onClick(() => { this.choose(y); })
                }, (y: number) => String(y))
              }
            }.scrollable(ScrollDirection.Horizontal).layoutWeight(1).scrollBar(BarState.Off)
            Button('关闭').fontColor($r('app.color.color_yb_close_text')).backgroundColor($r('app.color.color_yb_close_bg')).onClick(() => { this.close(); })
          }.width('100%')
          Progress({ value: this.current + 1, total: 11 }).color($r('app.color.color_yb_progress')).backgroundColor($r('app.color.color_yb_progress_bg'))
          Swiper(this.controller) {
            ForEach(this.pages, (page: Chapter, index: number) => {
              Column() {
                this.leaf(page, index)
              }.width('100%').height('100%')
            }, (page: Chapter) => this.year + '-' + page.name)
          }.layoutWeight(1).width('100%').index(this.current).loop(false).indicator(false)
          .onChange((index: number) => { this.current = index; })
          Row() {
            Button('上一章').enabled(this.current > 0).backgroundColor($r('app.color.color_yb_prev_bg'))
              .onClick(() => { this.controller.showPrevious(); })
            Blank()
            Text((this.current + 1) + ' / 11').fontSize(14).fontColor($r('app.color.color_yb_counter'))
            Blank()
            Button(this.current === 10 ? '重读' : '下一章').backgroundColor($r('app.color.color_yb_next_bg')).fontColor($r('app.color.color_yb_dark_text'))
              .onClick(() => {
                if (this.current === 10) this.controller.changeIndex(0, false);
                else this.controller.showNext();
              })
          }.width('100%')
        }.padding({ top: 54, bottom: 36, left: 24, right: 24 }).width('100%').height('100%')
        .backgroundColor(this.current >= 9 ? $r('app.color.color_yb_bg_deep') : $r('app.color.color_yb_bg_overlay'))
      }.width('100%').height('100%').backgroundColor($r('app.color.color_yb_bg'))
    }.hideTitleBar(true)
  }
}
