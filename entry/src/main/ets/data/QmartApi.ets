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
import { hilog } from '@kit.PerformanceAnalysisKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { AppCategory, AppInfo, FORMAT_APP, FORMAT_HAP, SOURCE_QMART, VersionInfo } from '../model/AppInfo';
import { fetchJson } from './StoreApi';

/*
 * Qmart (https://mart.qabc.net), a third-party catalogue of HarmonyOS apps,
 * most of them published as GitHub release assets. Its own client signs every
 * package on the phone with the user's Huawei developer account and installs
 * it over wireless debugging; this store needs none of that: it installs the
 * published package with the system installer, and the system asks the user
 * before installing a package whose signature it cannot verify.
 */
export const QMART_HOST: string = 'mart.qabc.net';
const QMART_URL: string = 'https://' + QMART_HOST;
// The list endpoint returns the whole catalogue in one response.
const API_APPS: string = QMART_URL + '/api/v1/apps';
const DEVICE_PHONE: string = 'phone';
const STATUS_PUBLISHED: string = 'published';
export const QMART_TAG: string = 'Qmart';

interface QmartApp {
  slug: string;
  bundle_name: string;
  name: string;
  subtitle?: string | null;
  category?: string | null;
  icon_url?: string | null;
  github_repo?: string | null;
  supported_devices?: string[] | null;
  min_api_version?: number | null;
  status?: string | null;
  download_count?: number | null;
  developer_name?: string | null;
  developer_name_override?: string | null;
  owner_display_name?: string | null;
  latest_version?: string | null;
  updated_at?: string | null;
  published_at?: string | null;
}

interface QmartRelease {
  tag_name?: string | null;
  version_name?: string | null;
  is_prerelease?: boolean | null;
  asset_name?: string | null;
  asset_url?: string | null;
  asset_size?: number | null;
  sha256?: string | null;
  min_api_version?: number | null;
  package_kind?: string | null;
  published_at?: string | null;
}

interface QmartAppDetail extends QmartApp {
  description?: string | null;
  releases?: QmartRelease[] | null;
}

/** HarmonyOS writes API levels as 50000012 or 260000026: the level is the last three digits. */
function apiLevel(v: number | null | undefined): number {
  const n: number = v ?? 0;
  return n > 1000 ? n % 1000 : n;
}

function deviceApi(): number {
  try {
    return deviceInfo.sdkApiVersion;
  } catch (err) {
    return 0;
  }
}

function absolute(url: string | null | undefined): string {
  const u: string = url ?? '';
  if (u === '' || u.startsWith('http://') || u.startsWith('https://')) {
    return u;
  }
  return QMART_URL + (u.startsWith('/') ? u : '/' + u);
}

function isGameCategory(category: string): boolean {
  return category.indexOf('游戏') >= 0 || category.toLowerCase().indexOf('game') >= 0;
}

/** Can this device run the app at all: a phone build, at an API level it has. */
function runsHere(a: QmartApp, api: number): boolean {
  if (a.status && a.status !== STATUS_PUBLISHED) {
    return false;
  }
  if (!a.bundle_name || !a.slug) {
    return false;
  }
  const devices: string[] = a.supported_devices ?? [];
  if (devices.length > 0 && devices.indexOf(DEVICE_PHONE) < 0) {
    return false;
  }
  return api <= 0 || apiLevel(a.min_api_version) <= api;
}

function toAppInfo(a: QmartApp, rank: number): AppInfo {
  const info: AppInfo = new AppInfo();
  info.source = SOURCE_QMART;
  info.sourceId = a.slug;
  info.packageName = a.bundle_name;
  info.name = a.name;
  info.vendor = a.developer_name_override || a.developer_name || a.owner_display_name || '';
  const category: string = a.category ?? '';
  info.category = isGameCategory(category) ? AppCategory.GAME : AppCategory.APP;
  // The first tag is what list rows show: it marks the app as coming from Qmart.
  info.tags = category !== '' ? [QMART_TAG, category] : [QMART_TAG];
  info.iconUrl = absolute(a.icon_url);
  info.totalDownloads = a.download_count ?? 0;
  info.recentRank = rank;
  info.sourceUrl = a.github_repo ? 'https://github.com/' + a.github_repo : '';
  info.developerUrl = info.sourceUrl;
  const latest: VersionInfo = new VersionInfo();
  latest.versionName = a.latest_version ?? '';
  // Qmart has no reliable version code, so its apps never show as updatable.
  latest.versionCode = 0;
  latest.minApi = apiLevel(a.min_api_version);
  // Known once the detail is loaded: the list has no package URL.
  latest.downloadUrl = '';
  info.latest = latest;
  return info;
}

function toVersion(r: QmartRelease): VersionInfo {
  const v: VersionInfo = new VersionInfo();
  v.versionName = r.version_name || r.tag_name || '';
  v.versionCode = 0;
  v.minApi = apiLevel(r.min_api_version);
  v.fileSize = r.asset_size ?? 0;
  v.format = r.package_kind === FORMAT_APP ? FORMAT_APP : FORMAT_HAP;
  v.sha256 = (r.sha256 ?? '').toLowerCase();
  v.downloadUrl = r.asset_url ?? '';
  v.releaseTime = r.published_at ?? '';
  return v;
}

function installable(r: QmartRelease): boolean {
  const kind: string = r.package_kind ?? FORMAT_HAP;
  return !!r.asset_url && (kind === FORMAT_HAP || kind === FORMAT_APP);
}

function newestFirst(a: string | null | undefined, b: string | null | undefined): number {
  return (b ?? '').localeCompare(a ?? '');
}

/** Every Qmart app this device can run, most recently updated first. */
export async function fetchQmartCatalog(): Promise<AppInfo[]> {
  const apps: QmartApp[] = JSON.parse(await fetchJson(API_APPS)) as QmartApp[];
  const api: number = deviceApi();
  const usable: QmartApp[] = apps.filter((a: QmartApp) => runsHere(a, api));
  usable.sort((a: QmartApp, b: QmartApp) => newestFirst(a.updated_at ?? a.published_at, b.updated_at ?? b.published_at));
  return usable.map((a: QmartApp, i: number) => toAppInfo(a, i));
}

/** Full listing of one Qmart app; latest is its newest installable release. */
export async function fetchQmartDetail(summary: AppInfo): Promise<AppInfo> {
  const text: string = await fetchJson(API_APPS + '/' + encodeURIComponent(summary.sourceId));
  const detail: QmartAppDetail = JSON.parse(text) as QmartAppDetail;
  const info: AppInfo = toAppInfo(detail, summary.recentRank);
  info.hasDetail = true;
  const subtitle: string = detail.subtitle ?? '';
  const description: string = detail.description ?? '';
  info.description = subtitle !== '' && description.indexOf(subtitle) < 0 ?
    subtitle + (description !== '' ? '\n\n' + description : '') : description;
  info.releaseTime = detail.published_at ?? '';
  const releases: QmartRelease[] = (detail.releases ?? []).filter((r: QmartRelease) => installable(r));
  releases.sort((a: QmartRelease, b: QmartRelease) => newestFirst(a.published_at, b.published_at));
  // A pre-release is offered only when there is nothing else.
  const stable: QmartRelease[] = releases.filter((r: QmartRelease) => !r.is_prerelease);
  info.versions = (stable.length > 0 ? stable : releases).map((r: QmartRelease) => toVersion(r));
  if (info.versions.length > 0) {
    info.latest = info.versions[0];
  }
  return info;
}
