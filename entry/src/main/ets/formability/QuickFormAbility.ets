import { FormExtensionAbility, formBindingData, formInfo } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';

export default class QuickFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const id = String(want.parameters?.[formInfo.FormParam.IDENTITY_KEY] ?? '');
    if (!/^[0-9]+$/.test(id)) return formBindingData.createFormBindingData({});
    try {
      return this.bindCard(id);
    } catch (err) {
      return formBindingData.createFormBindingData({});
    }
  }

  private bindCard(id: string): formBindingData.FormBindingData {
    const token = util.generateRandomUUID();
    const file = fileIo.openSync(this.context.filesDir + '/quick_' + id,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, token);
    } finally {
      fileIo.closeSync(file);
    }
    return formBindingData.createFormBindingData({ cardId: id, ticket: token });
  }

  onRemoveForm(formId: string): void {
    if (!/^[0-9]+$/.test(formId)) return;
    const path = this.context.filesDir + '/quick_' + formId;
    try {
      if (fileIo.accessSync(path)) fileIo.unlinkSync(path);
    } catch (err) {
      // Removal can race with application data cleanup.
    }
  }
}
