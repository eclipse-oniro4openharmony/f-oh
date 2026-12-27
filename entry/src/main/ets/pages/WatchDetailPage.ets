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
import { AppState, installManager, Phase } from '../data/InstallManager';
import { AppContext } from '../common/AppContext';
import { formatBytes } from '../common/Format';
import { DetailParams } from '../common/Nav';
import { ActionButton } from '../components/ActionButton';
import { AppIcon } from '../components/AppIcon';
import { watchInset } from './WatchIndex';

/** An app on the watch: install, open or remove it, then read about it. */
@ComponentV2
export struct WatchDetailPage {
  @Param @Require params: DetailParams;
  @Local app: AppInfo | undefined = undefined;
  @Local failed: boolean = false;
  @Local confirming: boolean = false;

  aboutToAppear(): void {
    this.app = catalog.find(this.params.packageName);
    this.load();
  }

  async load(): Promise<void> {
    this.failed = false;
    try {
      this.app = await catalog.detail(this.params.packageName);
    } catch (err) {
      this.failed = true;
    }
  }

  @Builder
  Confirm(app: AppInfo) {
    Column() {
      Text(AppContext.str($r('app.string.uninstall_confirm_title'), app.name))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .textAlign(TextAlign.Center)
      Text($r('app.string.uninstall_confirm_body'))
        .fontSize(11)
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
        .margin({ top: 4, bottom: 14 })
      Row({ space: 20 }) {
        Button({ type: ButtonType.Circle }) {
          SymbolGlyph($r('sys.symbol.xmark')).fontSize(20).fontColor([Color.White])
        }
        .width(46)
        .height(46)
        .backgroundColor($r('app.color.surface_variant'))
        .accessibilityText($r('app.string.cancel'))
        .onClick(() => {
          this.confirming = false;
        })

        Button({ type: ButtonType.Circle }) {
          SymbolGlyph($r('sys.symbol.trash')).fontSize(20).fontColor([Color.White])
        }
        .width(46)
        .height(46)
        .backgroundColor('#E84026')
        .accessibilityText($r('app.string.action_uninstall'))
        .onClick(() => {
          this.confirming = false;
          installManager.uninstall(app);
        })
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 14, right: 14 })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  Line(label: Resource, value: string) {
    if (value !== '') {
      Row() {
        Text(label)
          .fontSize(11)
          .fontColor($r('app.color.text_secondary'))
        Text(value)
          .fontSize(11)
          .fontColor(Color.White)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
          .margin({ left: 8 })
      }
      .width('100%')
    }
  }

  info(): AppInfo {
    return this.app ?? new AppInfo();
  }

  // Reads this.app itself: @Builder arguments are evaluated once, and the
  // details arrive after the page is up.
  @Builder
  Page(state: AppState) {
    Scroll() {
      Column({ space: 6 }) {
        AppIcon({ url: this.info().iconUrl, name: this.info().name, iconSize: 48 })
        Text(this.info().name)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .textAlign(TextAlign.Center)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.info().vendor)
          .fontSize(11)
          .fontColor($r('app.color.text_secondary'))
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        ActionButton({ app: this.info(), appState: state, watch: true })
          .margin({ top: 4 })

        if (this.info().description !== '') {
          Text(this.info().description)
            .width('100%')
            .fontSize(12)
            .fontColor(Color.White)
            .margin({ top: 6 })
        } else if (this.failed) {
          Text($r('app.string.error_title'))
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: 6 })
            .onClick(() => this.load())
        }

        Column({ space: 4 }) {
          this.Line($r('app.string.detail_version'), this.info().latest.versionName)
          this.Line($r('app.string.detail_size'), formatBytes(this.info().latest.fileSize))
          if (this.info().isBuiltFromSource()) {
            Text($r('app.string.trust_built_from_source'))
              .width('100%')
              .fontSize(11)
              .fontColor($r('app.color.success'))
          }
        }
        .margin({ top: 6 })

        if ((state.phase === Phase.INSTALLED || state.phase === Phase.UPDATABLE) &&
          !installManager.isSelf(this.info().packageName)) {
          Button($r('app.string.action_uninstall'), { type: ButtonType.Capsule })
            .width('100%')
            .height(36)
            .margin({ top: 8 })
            .fontSize(13)
            .fontColor($r('app.color.danger'))
            .backgroundColor($r('app.color.danger_soft'))
            .onClick(() => {
              this.confirming = true;
            })
        }
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: watchInset(), bottom: watchInset() + 14 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
  }

  build() {
    NavDestination() {
      if (this.app === undefined) {
        Column() {
          LoadingProgress().width(40).height(40).color($r('app.color.brand'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.confirming) {
        this.Confirm(this.app)
      } else {
        this.Page(installManager.stateOf(this.app.packageName))
      }
    }
    .hideTitleBar(true)
    .backgroundColor(Color.Black)
    .onBackPressed(() => {
      // Back leaves the question before it leaves the page.
      const asked: boolean = this.confirming;
      this.confirming = false;
      return asked;
    })
  }
}
