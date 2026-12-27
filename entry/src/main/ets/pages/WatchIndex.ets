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
import { catalog, LoadState } from '../data/Catalog';
import { AppState, installManager, Phase } from '../data/InstallManager';
import { AppContext } from '../common/AppContext';
import { Device } from '../common/Device';
import { DetailParams, Nav, navStack, Routes } from '../common/Nav';
import { AppIcon } from '../components/AppIcon';
import { WatchDetailPage } from './WatchDetailPage';
import { WatchSearchPage } from './WatchSearchPage';

/** Room above and below a page, so its ends clear the corners of a round face. */
export function watchInset(): number {
  return Device.isRound() ? 40 : 14;
}

/** One app in a watch list: icon, name, and what the watch knows about it. */
@ComponentV2
export struct WatchAppRow {
  @Param @Require app: AppInfo;
  @Param @Require appState: AppState;

  status(): ResourceStr {
    if (this.appState.phase === Phase.DOWNLOADING && this.appState.progress >= 0) {
      return Math.round(this.appState.progress * 100) + '%';
    }
    if (this.appState.isBusy()) {
      return $r('app.string.state_installing');
    }
    if (this.appState.phase === Phase.UPDATABLE) {
      return $r('app.string.badge_update');
    }
    return this.appState.phase === Phase.INSTALLED ? $r('app.string.badge_installed') : this.app.vendor;
  }

  build() {
    Row({ space: 8 }) {
      AppIcon({ url: this.app.iconUrl, name: this.app.name, iconSize: 34 })
      Column() {
        Text(this.app.name)
          .width('100%')
          .textAlign(TextAlign.Start)
          .wordBreak(WordBreak.BREAK_ALL)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.status())
          .width('100%')
          .textAlign(TextAlign.Start)
          .wordBreak(WordBreak.BREAK_ALL)
          .fontSize(11)
          .fontColor(this.appState.phase >= Phase.UPDATABLE ? $r('app.color.brand') : $r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .height(50)
    .padding({ left: 9, right: 9 })
    .borderRadius(25)
    .backgroundColor($r('app.color.surface_variant'))
    .onClick(() => Nav.openApp(this.app.packageName))
  }
}

/** The store on a watch: one list of the apps made for it, newest first. */
@Entry
@ComponentV2
struct WatchIndex {
  aboutToAppear(): void {
    catalog.load(false);
  }

  onPageShow(): void {
    // Apps may have been installed or removed since the store was last in front.
    if (catalog.state === LoadState.READY) {
      installManager.sync(catalog.apps);
    }
  }

  @Builder
  RouteMap(name: string, param: Object) {
    if (name === Routes.DETAIL) {
      WatchDetailPage({ params: param as DetailParams })
    } else if (name === Routes.SEARCH) {
      WatchSearchPage()
    }
  }

  @Builder
  Message(title: Resource, body: Resource) {
    Text(title)
      .fontSize(15)
      .fontWeight(FontWeight.Medium)
      .fontColor(Color.White)
      .textAlign(TextAlign.Center)
    Text(body)
      .fontSize(12)
      .fontColor($r('app.color.text_secondary'))
      .textAlign(TextAlign.Center)
      .margin({ top: 4, bottom: 10 })
  }

  @Builder
  Header() {
    Column({ space: 8 }) {
      Text($r('app.string.watch_title'))
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)
      Row({ space: 6 }) {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(16)
          .fontColor([$r('app.color.text_secondary')])
        Text($r('app.string.watch_search'))
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
      }
      .height(34)
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .borderRadius(17)
      .backgroundColor($r('app.color.surface_variant'))
      .onClick(() => Nav.openSearch())

      if (installManager.updateCount(catalog.apps) > 0) {
        Button(AppContext.str($r('app.string.watch_updates'), installManager.updateCount(catalog.apps)),
          { type: ButtonType.Capsule })
          .width('100%')
          .height(36)
          .fontSize(13)
          .fontColor($r('app.color.on_brand'))
          .backgroundColor($r('app.color.brand'))
          .onClick(() => installManager.updateAll(catalog.apps))
      }
    }
    .width('100%')
    .padding({ bottom: 2 })
  }

  build() {
    Navigation(navStack) {
      if (catalog.state === LoadState.READY && catalog.apps.length > 0) {
        List({ space: 6 }) {
          ListItem() {
            this.Header()
          }

          ForEach(catalog.recentAll(), (app: AppInfo) => {
            ListItem() {
              WatchAppRow({ app: app, appState: installManager.stateOf(app.packageName) })
            }
          }, (app: AppInfo) => app.packageName + ':' + app.latest.versionCode)
        }
        .width('100%')
        .height('100%')
        .contentStartOffset(watchInset())
        .contentEndOffset(watchInset() + 14)
        .padding({ left: 8, right: 8 })
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      } else {
        Column() {
          if (catalog.state === LoadState.ERROR || catalog.state === LoadState.READY) {
            if (catalog.state === LoadState.ERROR) {
              this.Message($r('app.string.error_title'), $r('app.string.error_body'))
            } else {
              this.Message($r('app.string.watch_empty_title'), $r('app.string.watch_empty_body'))
            }
            Button($r('app.string.action_retry'), { type: ButtonType.Capsule })
              .height(36)
              .fontSize(13)
              .fontColor($r('app.color.on_brand'))
              .backgroundColor($r('app.color.brand'))
              .onClick(() => catalog.load(true))
          } else {
            LoadingProgress()
              .width(40)
              .height(40)
              .color($r('app.color.brand'))
          }
        }
        .width('100%')
        .height('100%')
        .padding({ left: 16, right: 16 })
        .justifyContent(FlexAlign.Center)
      }
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .hideToolBar(true)
    .navDestination(this.RouteMap)
    .backgroundColor(Color.Black)
  }
}
