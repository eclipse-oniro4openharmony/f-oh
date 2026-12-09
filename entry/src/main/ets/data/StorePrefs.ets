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
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppContext } from '../common/AppContext';

// Shared with SearchHistory.
const FILE: string = 'store_prefs';
const KEY_QMART: string = 'qmart_catalog';

function store(): preferences.Preferences | undefined {
  if (AppContext.ability === undefined) {
    return undefined;
  }
  try {
    return preferences.getPreferencesSync(AppContext.ability, { name: FILE });
  } catch (err) {
    hilog.warn(0x0000, 'StorePrefs', 'preferences: %{public}s', (err as BusinessError).message);
    return undefined;
  }
}

/** User settings of the store, kept across launches. */
export class StorePrefs {
  /** List the third-party Qmart catalogue next to the Oniro one. Off unless the user turns it on. */
  static qmartEnabled(): boolean {
    const p: preferences.Preferences | undefined = store();
    return p !== undefined && p.getSync(KEY_QMART, false) === true;
  }

  static setQmartEnabled(enabled: boolean): void {
    const p: preferences.Preferences | undefined = store();
    if (p === undefined) {
      return;
    }
    p.putSync(KEY_QMART, enabled);
    p.flush().catch(() => {
    });
  }
}
