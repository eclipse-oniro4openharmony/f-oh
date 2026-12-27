/*
 * Copyright (C) 2026 Eclipse Oniro for OpenHarmony
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */
import { AppInfo } from '../model/AppInfo';
import { catalog } from '../data/Catalog';
import { installManager } from '../data/InstallManager';
import { AppContext } from '../common/AppContext';
import { WatchAppRow, watchInset } from './WatchIndex';

/** Search on the watch: a field for the watch keyboard, and the matches under it. */
@ComponentV2
export struct WatchSearchPage {
  @Local query: string = '';

  build() {
    NavDestination() {
      List({ space: 6 }) {
        ListItem() {
          TextInput({ text: this.query, placeholder: $r('app.string.watch_search') })
            .width('100%')
            .height(36)
            .fontSize(13)
            .fontColor(Color.White)
            .placeholderColor($r('app.color.text_secondary'))
            .backgroundColor($r('app.color.surface_variant'))
            .enterKeyType(EnterKeyType.Search)
            .onChange((text: string) => {
              this.query = text;
            })
        }

        ForEach(catalog.search(this.query), (app: AppInfo) => {
          ListItem() {
            WatchAppRow({ app: app, appState: installManager.stateOf(app.packageName) })
          }
        }, (app: AppInfo) => app.packageName + ':' + app.latest.versionCode)

        if (this.query.trim() !== '' && catalog.search(this.query).length === 0) {
          ListItem() {
            Text(AppContext.str($r('app.string.empty_search_title'), this.query.trim()))
              .width('100%')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .textAlign(TextAlign.Center)
              .margin({ top: 8 })
          }
        }
      }
      .width('100%')
      .height('100%')
      .contentStartOffset(watchInset())
      .contentEndOffset(watchInset() + 14)
      .padding({ left: 8, right: 8 })
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring)
    }
    .hideTitleBar(true)
    .backgroundColor(Color.Black)
  }
}
