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
import { deviceInfo } from '@kit.BasicServicesKit';
import { display } from '@kit.ArkUI';

const WEARABLE: string = 'wearable';

export class Device {
  static isWatch(): boolean {
    return deviceInfo.deviceType === WEARABLE;
  }

  /** Round watch faces cut the corners off: pages need more room at the top and bottom. */
  static isRound(): boolean {
    try {
      return display.getDefaultDisplaySync().screenShape === display.ScreenShape.ROUND;
    } catch (err) {
      return false;
    }
  }

  /**
   * Whether a package built for these device types installs here, by the same
   * rule as the system's installer. OpenHarmony calls a phone 'default' or
   * 'phone' depending on the build, so the two match.
   */
  static runs(deviceTypes: string[]): boolean {
    const own: string = deviceInfo.deviceType;
    if (deviceTypes.indexOf(own) >= 0) {
      return true;
    }
    return (own === 'default' || own === 'phone') &&
      (deviceTypes.indexOf('default') >= 0 || deviceTypes.indexOf('phone') >= 0);
  }

  /**
   * Whether to offer a version here. A store that does not say which devices a
   * version is for (an older server, or a package it has not read) lists phone
   * and tablet apps. A tablet may be set up to run phone apps too, so it hides
   * only what is made for watches alone.
   */
  static offers(deviceTypes: string[]): boolean {
    if (deviceTypes.length === 0) {
      return !Device.isWatch();
    }
    if (deviceInfo.deviceType === WEARABLE || deviceInfo.deviceType === 'default' || deviceInfo.deviceType === 'phone') {
      return Device.runs(deviceTypes);
    }
    return Device.runs(deviceTypes) || deviceTypes.some((t: string) => t !== WEARABLE);
  }

  /** The device type to ask the store for, or '' to list everything and choose here. */
  static storeFilter(): string {
    const own: string = deviceInfo.deviceType;
    return own === WEARABLE || own === 'default' || own === 'phone' ? own : '';
  }
}
