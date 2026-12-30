const storage = new LocalStorage();

@Entry(storage)
@Component
struct QuickCard {
  @LocalStorageProp('cardId') cardId: string = '';
  @LocalStorageProp('ticket') ticket: string = '';

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Image($r('app.media.muse')).width('100%').height('100%').objectFit(ImageFit.Cover)
      Text(this.ticket.length === 36 ? '＋  记一下' : '打开手记')
        .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FFFAEA')
        .textAlign(TextAlign.Center).backgroundColor('#EF204A40')
        .width('82%').height(44).borderRadius(22).margin({ bottom: 14 })
    }.width('100%').height('100%').backgroundColor('#E8EAD9')
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: { cardId: this.cardId, ticket: this.ticket }
      });
    })
  }
}
