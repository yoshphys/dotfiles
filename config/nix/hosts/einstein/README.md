# Raspberry Pi 5 - Time Machine backup + WiFi AP

## 構成

- **OS**: NixOS (flake, [nvmd/nixos-raspberrypi](https://github.com/nvmd/nixos-raspberrypi) 経由)
- **Boot/root**: microSD (SanDisk Max Endurance 128GB)
- **データ用SSD**: KIOXIA 2TB x2、Pimoroni NVMe Base Duo経由。RAID不使用、各SSDが独立したTime Machine宛先(`/mnt/tm1`, `/mnt/tm2`、それぞれ別のMac用)
- **WiFi**: 既存ルーターへのサブAP(ブリッジモード、別サブネットにはしない)
- **SDカード保護**: journaldはvolatile(RAM)、/tmpはtmpfs、swapはzram。SDへの継続的な書き込みを極力減らす

## ファイル

```
flake.nix
hosts/einstein/configuration.nix   # hostname, user, ssh, 基本設定
hosts/einstein/configtxt.nix       # PCIe (NVMe Base Duo用) 有効化
modules/sd-protection.nix       # SDカード書き込み削減
modules/wifi-ap.nix             # hostapd + bridge (サブAP)
modules/timemachine.nix         # SSDマウント + Samba (vfs_fruit) + avahi
scripts/format-ssds.sh          # SSD初期化(手動・一度だけ実行)
```

## デプロイ前に必ず編集するもの

1. `hosts/einstein/configuration.nix` — `yosh` ユーザーの `openssh.authorizedKeys.keys` を自分の公開鍵に置き換える
2. `modules/wifi-ap.nix` — `ssid` を実際のSSIDに変更。バンド(`band`)やチャンネルも必要なら調整
3. `modules/timemachine.nix` — `hosts allow` のサブネットを実際のLANに合わせる(デフォルトは `192.168.1.0/24`)
4. WiFiのパスフレーズは **Nixファイルには書かない**。デプロイ後、Pi上で直接:
   ```
   sudo install -m600 /dev/stdin /etc/hostapd-wifi-psk <<< 'your-passphrase'
   sudo systemctl restart hostapd
   ```
5. Sambaのパスワードも同様に、デプロイ後Pi上で設定(nixストアは誰でも読めるので平文は置かない):
   ```
   sudo smbpasswd -a tm1
   sudo smbpasswd -a tm2
   ```

## セットアップ手順

`flake.nix` は `nixos-raspberrypi.nixosModules.sd-image` を含めているので、`einstein` 構成から直接 `config.system.build.sdImage` が作れる(評価済み・`nix flake check`通過)。インストーラ経由の二段階デプロイは不要。ただしこれは **aarch64-linux のビルド** なので、Mac(Apple Silicon)側に aarch64-linux ビルダーが必要:

```
nix show-config | grep builders   # 空なら未設定
```

### 方法A: ローカルにaarch64-linuxビルダーがある場合

```
nix build --accept-flake-config .#nixosConfigurations.einstein.config.system.build.sdImage
# 出力された .img.zst をSDカードに書き込む (Raspberry Pi Imagerや dd で)
```

nix-darwinを使っているなら `nix.linux-builder.enable = true;` を設定すれば、Apple Siliconならエミュレーションなしでこのビルダーが使える(一度セットアップすれば以後もずっと使える)。

### 方法B: ビルダーがない場合 (Pi自身にビルドさせる)

まず汎用インストーライメージ(本構成は未適用)を焼いて起動:

```
nix --accept-flake-config build github:nvmd/nixos-raspberrypi#installerImages.rpi5
# 出力されたイメージをSDカードに書き込む
```

SDカードをPi 5に挿して起動。HDMIまたはシリアルコンソールにランダム生成されたSSH接続情報が表示される。そのIPに向けて、このリポジトリのディレクトリから:

```
nixos-rebuild switch --flake .#einstein --target-host root@<installerのIP> --build-host root@<installerのIP>
```

(`--build-host` もPi側にすることで、Mac側にビルダーがなくても良い。初回はキャッシュ込みでもそれなりに時間がかかる)

これで `einstein` が本来の構成に切り替わる。

### 3. SSD初期化

SSDをNVMe Base Duoに挿した状態でPiを起動し、SSH接続後:

```
scp scripts/format-ssds.sh root@einstein.local:/root/
ssh root@einstein.local 'bash /root/format-ssds.sh'
```

`lsblk` の出力を見て、どちらのSSDがどちらの物理ドライブか確認してから実行すること(破壊的操作)。

### 4. Mac側でTime Machineに登録

Finderの「移動」→「サーバへ接続」で `smb://einstein.local` に接続、`tm1`または`tm2`でログイン後、システム設定のTime MachineでそのボリュームをバックアップディスクとしてMacごとに選択する。

## 既知の注意点

- RPi5のオンボードイーサネットのインターフェース名が `eth0` ではなく `end0` などになっている場合、`modules/wifi-ap.nix` を修正すること(初回起動後 `ip link` で確認)
- `nixos-raspberrypi` はまだ発展中のコミュニティflakeなので、`flake.lock` を更新する際はREADMEの変更点を確認すること
- EEPROM/ブートローダーファームウェアは2024-05-17以降のものを推奨(NVMe Base Duoの動作要件)。`rpi-eeprom-update` で確認・更新可能
