
import emitter from '@ohos.events.emitter';
import geoLocationManager from '@ohos.geoLocationManager';
import { wgs84ToGcj02 } from '../../core/common/util/CoordinateTransformUtils';
import { buildLocationTextContent } from '../../core/common/util/LocationMessageUtils';
import { LOCATION_PICK_SEND_EVENT_ID } from '../../core/common/event/LocationPickEvents';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

interface ILocJson {
  lat?: number;
  lon?: number;
  latitude?: number;
  longitude?: number;
  lng?: number;
  placeName?: string;
  address?: string;
}

function parsePickFlag(p: Record<string, Object> | null): boolean {
  if (p == null) {
    return false;
  }
  const v = p['pick'];
  const s = v != null ? `${v}` : '';
  return s === '1' || s === 'true';
}

@Entry
@Component
struct LocationPickerPage {
  @State isPickMode: boolean = false;
  @State placeName: string = '';
  @State address: string = '';
  @State wgsLat: string = '';
  @State wgsLon: string = '';
  @State gcjLat: string = '';
  @State gcjLon: string = '';
  @State manualPlace: string = '';
  @State manualLat: string = '';
  @State manualLon: string = '';
  @State locating: boolean = false;
  @State poiName: string = '';
  @State poiAddress: string = '';

  private emitSend(json: string): void {
    emitter.emit(String(LOCATION_PICK_SEND_EVENT_ID), { data: { contentJson: json } });
    this.getUIContext().getRouter().back();
  }

  private fillPreviewFromContent(rawEncoded: string): void {
    if (rawEncoded.length === 0) {
      return;
    }
    try {
      const json = decodeURIComponent(rawEncoded);
      const o = JSON.parse(json) as ILocJson;
      const lat = o.lat ?? o.latitude ?? 0;
      const lon = o.lon ?? o.longitude ?? o.lng ?? 0;
      this.placeName = o.placeName ?? '';
      this.address = o.address ?? '';
      if (lat !== 0 && lon !== 0) {
        this.wgsLat = String(lat);
        this.wgsLon = String(lon);
        const g = wgs84ToGcj02(lat, lon);
        this.gcjLat = g.lat.toFixed(6);
        this.gcjLon = g.lon.toFixed(6);
      }
    } catch (_e) {
    }
  }

  private async useCurrentLocation(): Promise<void> {
    this.locating = true;
    try {
      const req: geoLocationManager.CurrentLocationRequest = {
        scenario: geoLocationManager.LocationRequestScenario.UNSET,
        priority: geoLocationManager.LocationRequestPriority.FIRST_FIX,
        maxAccuracy: 100
      };
      const loc = await new Promise<geoLocationManager.Location>((resolve, reject) => {
        geoLocationManager.getCurrentLocation(req, (err: Error, location: geoLocationManager.Location) => {
          if (err != null) {
            reject(err);
          } else {
            resolve(location);
          }
        });
      });
      const lat = loc.latitude;
      const lon = loc.longitude;
      const accNum = loc.accuracy;
      const acc = accNum != null && accNum > 0 ? accNum : null;
      
      this.poiName = '';
      this.poiAddress = '';
      try {
        const available = await geoLocationManager.isGeocoderAvailable();
        if (available) {
          const req2: geoLocationManager.ReverseGeoCodeRequest = {
            locale: 'zh',
            latitude: lat,
            longitude: lon,
            maxItems: 1
          };
          const list = await geoLocationManager.getAddressesFromLocation(req2);
          if (Array.isArray(list) && list.length > 0) {
            const a0 = list[0] as Record<string, object | string | number | boolean | null | undefined>;
            const pn = (a0['placeName'] as string | undefined) ?? '';
            const locality = (a0['locality'] as string | undefined) ?? '';
            const roadName = (a0['roadName'] as string | undefined) ?? '';
            const subLocality = (a0['subLocality'] as string | undefined) ?? '';
            const admin = (a0['administrativeArea'] as string | undefined) ?? '';
            const name2 = (pn.trim().length > 0 ? pn.trim() : locality.trim());
            this.poiName = name2;
            const addr = (admin + (subLocality.length > 0 ? subLocality : '') + (roadName.length > 0 ? roadName : '')).trim();
            this.poiAddress = addr;
          }
        }
      } catch (_e2) {
      }
      const json = buildLocationTextContent(lat, lon, acc, this.poiName.length > 0 ? this.poiName : null);
      
      this.emitSend(json);
    } catch (_e) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_location_failed') });
      } catch {
      }
    } finally {
      this.locating = false;
    }
  }

  private sendManualCoords(): void {
    const lat = parseFloat(this.manualLat.trim());
    const lon = parseFloat(this.manualLon.trim());
    if (Number.isNaN(lat) || Number.isNaN(lon) || (lat === 0 && lon === 0)) {
      try {
        void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_location_coord_invalid') });
      } catch {
      }
      return;
    }
    const pn = this.manualPlace.trim();
    const json = buildLocationTextContent(lat, lon, null, pn.length > 0 ? pn : null);
    this.emitSend(json);
  }

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    const pick = parsePickFlag(p);
    this.isPickMode = pick;
    const raw = p['content'] as string | undefined;
    if (!pick && raw != null && raw.length > 0) {
      this.fillPreviewFromContent(raw);
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: this.isPickMode ? $r('app.string.location_pick_title') : $r('app.string.location_picker'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.isPickMode) {
        Column() {
          Text($r('app.string.location_coord_hint'))
            .fontSize(12)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 16, right: 16, top: 8 });
          Button(this.locating ? $r('app.string.location_locating') : $r('app.string.location_send_current'))
            .fontSize(15)
            .width('90%')
            .margin(12)
            .enabled(!this.locating)
            .onClick(() => { void this.useCurrentLocation(); });
          if (this.poiName.length > 0) {
            Column() {
              Text($r('app.string.location_poi_selected'))
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .padding({ left: 16, top: 8 });
              Text(this.poiName)
                .fontSize(15)
                .fontColor($r('app.color.text_primary'))
                .padding({ left: 16, right: 16, top: 4 });
              if (this.poiAddress.length > 0) {
                Text(this.poiAddress)
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                  .padding({ left: 16, right: 16, top: 2 });
              }
            }
            .width('100%');
          }
          Text($r('app.string.location_manual_section'))
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .padding({ left: 16, top: 16 });
          TextInput({ placeholder: $r('app.string.location_place_name_hint'), text: this.manualPlace })
            .width('90%')
            .margin(8)
            .onChange((v: string) => {
              this.manualPlace = v;
            });
          TextInput({ placeholder: $r('app.string.location_lat_hint'), text: this.manualLat })
            .width('90%')
            .margin(8)
            .onChange((v: string) => {
              this.manualLat = v;
            });
          TextInput({ placeholder: $r('app.string.location_lon_hint'), text: this.manualLon })
            .width('90%')
            .margin(8)
            .onChange((v: string) => {
              this.manualLon = v;
            });
          Button($r('app.string.location_send_manual'))
            .fontSize(15)
            .width('90%')
            .margin(12)
            .onClick(() => {
              this.sendManualCoords();
            });
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center);
      } else {
        Text($r('app.string.location_coord_hint'))
          .fontSize(12)
          .fontColor($r('app.color.text_tertiary'))
          .padding({ left: 16, right: 16, top: 8 });

        if (this.placeName.length > 0) {
          Text(this.placeName)
            .fontSize(18)
            .fontColor($r('app.color.text_primary'))
            .padding(16);
        }
        if (this.address.length > 0) {
          Text(this.address)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .padding({ left: 16, right: 16 });
        }
        if (this.wgsLat.length > 0) {
          Text(`WGS84: ${this.wgsLat}, ${this.wgsLon}`)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .padding(16);
          Row() {
            Text($r('app.string.location_gcj_label'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'));
            Text(`: ${this.gcjLat}, ${this.gcjLon}`)
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'));
          }
          .padding({ left: 16, right: 16 });
        }
        if (this.wgsLat.length === 0 && this.placeName.length === 0) {
          Text($r('app.string.placeholder_page_hint'))
            .fontSize(12)
            .fontColor($r('app.color.text_tertiary'))
            .padding(16);
        }
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start);
  }
}
