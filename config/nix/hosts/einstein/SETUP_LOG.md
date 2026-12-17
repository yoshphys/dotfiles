# セットアップ実績ログ

実際にやった手順の記録。`README.md`は汎用的な手順書、このファイルは「このマシンに対して実際に何をやったか」の時系列ログ。

## 1. 要件・方針決定

- 用途: macOS Time Machineバックアップ + WiFiアクセスポイント(既存LANへのブリッジ型サブAP)
- SSD(KIOXIA 2TB x2, Pimoroni NVMe Base Duo): RAIDにせず、個別の2ボリューム(`tm1`/`tm2`、Macごとに1台)
- NixOS構成: flakeベース + [`nvmd/nixos-raspberrypi`](https://github.com/nvmd/nixos-raspberrypi)(廃止された`raspberry-pi-nix`の後継コミュニティflake)

## 2. ハードウェア/flake周りの調査で分かったこと

- Pimoroni NVMe Base DuoはASM1182e PCIe Gen2スイッチ経由で2枚のM.2を単一のPCIe x1レーンにぶら下げる構成。Gen3にする意味がない(スイッチ自体がGen2)ので`pciex1_gen`は`2`に固定
- `nixos-raspberrypi`の`nixosModules.raspberry-pi-5.base`だけでは`fileSystems."/"`が定義されず、`nix flake check`がエラーになった → `nixosModules.sd-image`を追加することで解決(これが`fileSystems."/"`・`/boot/firmware`・`config.system.build.sdImage`を提供するモジュールだった)
- 副産物: `installerImages.rpi5`は内部的に`nixosConfigurations.rpi5-installer.config.system.build.sdImage`を指しているだけだったので、自分の`einstein`構成からも直接`sdImage`が作れることが判明。README初稿にあった「汎用インストーラ経由の二段階デプロイ」は不要と判断

## 3. ホスト名・SSID決定の経緯

- ホスト名: 当初`pi5tm`だったが味気ないので物理学者名に変更 → **`einstein`**(相対性理論=Time Machine繋がり)
- WiFi SSID: `maxwell` → `maxwell-5GHz`/`maxwell-2.4GHz`の2バンド運用を検討 → **RPi5のオンボードWiFiは物理的に1枚のラジオで2.4GHz/5GHz同時運用不可**と確認 → 単一バンド(2.4GHz)に決定 → バンド表記なしで最終的に **`hertz`** に決定

## 4. ローカルビルド環境の準備 (`~/dotfiles`側)

Mac(Apple Silicon, aarch64-darwin)はデフォルトでaarch64-linuxをビルドできないため、nix-darwinの`linux-builder`を有効化した。

- 編集: `~/dotfiles/config/nix/nix-darwin/default.nix` に `nix.linux-builder.enable = true;` を追加
- 実行: `sudo darwin-rebuild switch --flake ~/dotfiles`
- 確認: `launchctl list | grep linux-builder` → `org.nixos.linux-builder` が起動していることを確認

(この統合はまだ`hosts/einstein`を`~/dotfiles`に取り込むところまでは行っていない。`linux-builder`の有効化だけ先行して実施。本体の取り込みは実際に`~/dotfiles`へ組み込むタイミングで行う予定)

## 5. 本構成への値の埋め込み

| 項目 | 値 | 埋めた場所 |
|---|---|---|
| SSH公開鍵 | `~/.ssh/id_ed25519.pub` の内容 | `hosts/einstein/configuration.nix` |
| WiFi SSID | `hertz` | `modules/wifi-ap.nix` |
| WiFiバンド | `2g` (2.4GHz固定、同時デュアルバンド不可のため) | `modules/wifi-ap.nix` |
| LANサブネット | `192.168.11.0/24` (Macの`en0`のIP/ゲートウェイから判定) | `modules/timemachine.nix` の `hosts allow` |

WiFiパスフレーズ・Sambaパスワードは方針通りNixファイルには書いていない(デプロイ後にPi上で手動設定)。

## 6. ビルド・評価

```
cd ~/work/raspberrypi5
nix flake check --accept-flake-config --no-build   # all checks passed!
nix build --accept-flake-config '.#nixosConfigurations.einstein.config.system.build.sdImage' -L
```

値を埋めるたびに上記2コマンドを再実行(合計4回ビルド: 鍵なし初回 → SSH鍵埋め → SSID/サブネット埋め → SSID最終決定)。最終出力:

```
result/sd-image/nixos-image-rpi5-kernel.img.zst  (約1.5GB)
```

## 7. SDカードへの書き込み

- `diskutil list` でディスク一覧を確認
- `/dev/disk4` を特定(`diskutil info /dev/disk4` で `Device / Media Name: Micro SD/M2`, `Disk Size: 127.9 GB` を確認 — SanDisk Max Endurance 128GBと一致、内蔵ディスク`disk0`/`disk3`とは明確に区別できた)
- 書き込みコマンド:

```
diskutil unmountDisk /dev/disk4
zstd -dc result/sd-image/nixos-image-rpi5-kernel.img.zst | sudo dd of=/dev/rdisk4 bs=4m status=progress
```

## 8. 初回起動トラブル: emergency mode

初回起動時、モニタ+キーボードを繋いだところ emergency mode に落ちて root/yosh とも console からログインできない状態になった。

- **原因**: `modules/timemachine.nix` の `/mnt/tm1`・`/mnt/tm2` が `nofail` なしで `/dev/disk/by-label/tm1`・`tm2` を要求していた。SSDはまだフォーマット前(ラベルが存在しない)なので、systemdが必須マウントの失敗としてブートをemergency targetに落としていた。rootはロック、`yosh`もSSH鍵認証のみでローカルパスワード未設定だったため、コンソールからもリカバリ不可能だった
- **恒久修正**: `modules/timemachine.nix` の両エントリの`options`に `"nofail"` と `"x-systemd.device-timeout=10"` を追加(デバイスが存在しない/外れていてもブートをブロックしないように)
- **対応**: SDカードをMacに戻し、修正済み設定で`sdImage`を再ビルド→`/dev/disk4`に再度`dd`で書き込み直し(`cmdline.txt`をその場で編集してマウントをマスクする応急処置は検討したが、設定を直して焼き直す方がシンプルと判断しそちらを採用)

## 9. 焼き直し後の初回起動・ネットワーク診断

焼き直したSDカードで起動、emergency modeは解消(`nofail`修正が効いた)。ただし`ip link show`で`br0`が存在せず、`eth0`はIPv6リンクローカルのみでSSHできていた(mDNS経由)。調査の結果、原因は`networking.bridges."br0".interfaces`に`wlan0`も含めていたこと:

- **原因**: ブート時点で`wlan0`はまだmanaged(クライアント)モードのままで、WiFi NICはmanagedモードのままブリッジへのenslave(`ip link set wlan0 master br0`)を拒否する(`Error: Device does not allow enslaving to a bridge`)。この失敗で`br0-netdev.service`自体が丸ごと失敗し、`eth0`も巻き添えでブリッジに入らなかった
- **恒久修正**: `networking.bridges."br0".interfaces`からは`wlan0`を外して`eth0`だけにし、代わりにhostapd自身の`radios."wlan0".settings.bridge = "br0";`でAPモードに切り替わった後にブリッジへ追加させる方式に変更(`modules/wifi-ap.nix`)

## 10. デプロイ方式をSDカード焼き直しからネットワーク経由に変更

ネットワークが通るようになったので、以降は`nixos-rebuild switch --flake .#einstein --target-host yosh@einstein.local`でPiに直接デプロイする方式に切り替えた(SDカードの抜き差し・焼き直しが不要に)。

- Macに`nixos-rebuild`コマンド自体が無い(nix-darwinは`darwin-rebuild`のみ) → `nix run nixpkgs#nixos-rebuild -- ...`で呼び出す
- 初回デプロイで`nix-copy-closure`が「lacks a signature by a trusted key」で失敗 → Pi側の`nix.settings.trusted-users`に`yosh`が入っておらず、Mac上でローカルビルドした(署名のない)成果物を拒否されていた
  - 恒久修正: `hosts/einstein/configuration.nix`に`nix.settings.trusted-users = [ "yosh" ];`を追加
  - ただしこの修正自体をデプロイするには一度通さないといけない(鶏と卵) → `/etc/nix/nix.conf`はシンボリックリンクで直接編集不可だったため、リンクを外して実ファイルに置き換え、一時的に`trusted-users = root yosh`を追記して`nix-daemon`再起動 → それで初回デプロイが通り、以後は宣言的な設定がこの状態を再生成するようになった
- 試しに「Pi自身にビルドさせる」方式(`--build-host`もPiにする)も試したが、`eth0`がDHCPv4を持っておらず(ブリッジが直る前だったため)インターネットに出られず、`tarballs.nixos.org`の名前解決ができずビルド全滅。ブリッジ修正を先に適用する必要があった

## 11. WiFi認証まわりの2つの不具合

1. **`wpa2-sha256`モードで接続できない**: 一見SSIDは見えるが「Incorrect password」になる。`hostapd.nix`モジュールの`authentication.mode`で`"wpa2-sha256"`はWPA-PSK-SHA256という特殊なAKMスイートで、一般的なスマホ/PCの大半が対応していない。`"wpa2-sha1"`(ごく普通のWPA2-PSK)に変更して解決(`modules/wifi-ap.nix`)
2. 上記修正後も一度だけ接続できない事象があったが、原因はサーバ側の設定ではなく(`/etc/hostapd-wifi-psk`・レンダリングされた`hostapd.conf`とも完全に正しい内容だった)、hostapdプロセスを再起動したら何故か解消した(クライアント側の古いハンドシェイク状態が影響していた可能性)

## 12. SSD初期化・物理スロットとデバイス名の対応

NVMe Base Duoに2台のKIOXIA SSDを接続。`lsblk`上の`nvme0n1`/`nvme1n1`という列挙順と、スロットの物理的な"A"/"B"表記は**一致しなかった**(ソフトウェア側の推測だけでは確定できない):

- 実際にslot Aのドライブを一度抜いて確認 → **slot A = nvme1n1(シリアル`1G8CT1Q4Z2W1`)**、**slot B = nvme0n1(シリアル`1G8CT1Q1Z2W1`)**
- `scripts/format-ssds.sh`で `nvme1n1 → tm1`、`nvme0n1 → tm2` としてフォーマット・マウント完了
- `mount -a`だけだとマウントポイントが無くて失敗する(`/mnt/tm1`等は`nofail`でブート時にスキップされていたディレクトリが未作成のまま) → `systemctl restart mnt-tm1.mount mnt-tm2.mount`で解決(systemdのmountユニット経由だとマウントポイントを自動作成してくれる)

## 13. Samba・Time Machine動作確認

- `sudo smbpasswd -a tm1` / `tm2`でパスワード設定(ユーザー本人が実施)
- Mac Finderから`smb://einstein.local`に`tm1`で接続成功。共有一覧には`tm1`・`tm2`両方が見えるが、これはSMBの仕様上「共有名の一覧表示」と「実際のアクセス権限」が別だから。実際に`tm2`を選んでマウントしようとすると`valid users = tm2`で正しく弾かれることを確認済み

## 14. 運用方針の見直しとWiFi帯域変更

- 当初`git`/`gh`をPiに入れたが、デプロイ方式がMac側ビルド→closureをpushする方式(ソースコードの転送ではない)だったため、Pi自体がGitHubと通信する必要はないと判断し削除
- WiFi APを2.4GHz(channel 6)→5GHz(channel 36, UNII-1・非DFSなのでレーダー検出待ちなし)に変更
- `herdr`パッケージはこのnixpkgsリビジョンに実在しないことが判明(`nix eval`で該当コミットを直接引いても見つからず)。`~/dotfiles`の`debby`の`packages.nix`にも同名のエントリがあるが、そちらも現時点では同じnixpkgsリビジョンでは解決しない可能性がある(未調査、別件として保留)

## 15. コンソールからのログイン手段の確保

`yosh`はSSH鍵認証のみでローカルパスワード未設定だったため、ネットワーク/SSHが使えなくなると物理コンソールからも一切ログインできない(実際に第8節のemergency mode事件で踏んだ)。対策として`hashedPasswordFile`を追加しようとしたが、ハマりどころがあった:

- NixOSの`users.mutableUsers = true;`(デフォルト)では、`hashedPassword`/`hashedPasswordFile`含め**全てのパスワードオプションは「ユーザー新規作成時」にしか適用されない**。`yosh`は既に(パスワードなしの状態で)作成済みだったため、後から`hashedPasswordFile`を設定しても無視される
- 対応: ドキュメントに明記された逃げ道どおり、`sudo usermod --password '<ハッシュ>' yosh`で一度だけ命令的に設定。以後`nixos-rebuild switch`しても(mutableUsers=trueの挙動により)この値は上書きされない
- パスワードハッシュは`mkpasswd -m sha-512`で生成し、ハッシュ値のみを`/etc/yosh-password-hash`(nix storeの外、600権限)に保存。`configuration.nix`には`users.users.yosh.hashedPasswordFile = "/etc/yosh-password-hash";`を記載(将来このユーザーを作り直す場合の参照用。現状の有効なパスワードは上記`usermod`によるもの)

## 16. 共有名を tm1/tm2 → tma/tmb に変更(物理スロットA/Bと対応)

まだ実バックアップを走らせる前だったので、このタイミングでリネーム。

- `modules/timemachine.nix`: fileSystems・users/groups・samba共有・avahiのdk0/dk1を全て`tma`/`tmb`に置き換え
- Pi上で`umount` → `e2label /dev/nvme1n1p1 tma` / `e2label /dev/nvme0n1p1 tmb` → `nixos-rebuild switch`でデプロイ
- デプロイログで`removing user 'tm1'`等が出力され、古い`tm1`/`tm2`のUnixアカウント・グループは自動的に削除された(`mutableUsers=true`でも、config上から消した宣言的ユーザーはちゃんと削除される。パスワードの「初回作成時にしか適用されない」制約とは別の話)
- 古いSambaパスワードDBエントリ(`tm1`/`tm2`)は`pdbedit -x`で削除(「Unixアカウントが見つからない」という警告は出るが実際には削除される)
- 新規に`sudo smbpasswd -a tma` / `tmb`でパスワード設定

### ハマりどころ1: avahiが古い共有名を配信し続ける

共有名変更後、Mac側のTime Machineディスク一覧に新しい`tma`/`tmb`が出てこず、古い`tm1`/`tm2`だけが見える状態になった。

- **原因**: `/etc/avahi/services/timemachine.service`ファイル自体は正しく更新されていたが、`avahi-daemon`がinotifyでの自動検知に失敗したらしく、古いTXTレコード(`dk0=adVN=tm1`等)を配信し続けていた(`avahi-browse -art`で確認)
- **対応**: `sudo systemctl restart avahi-daemon`で強制的に再読み込みさせて解決

### ハマりどころ2: マウントポイントの所有権

avahi修正後、Time Machineで`tma`を選択すると「The selected network backup disk does not allow reading, writing and appending」というエラーになった。

- **原因**: `mkfs.ext4`で作成したばかりのext4ボリュームのルートディレクトリは`root:root`・`0755`のまま。Sambaは`force user = tma`で`tma`として動作するが、そのユーザーには書き込み権限がなかった
- **対応**: `chown tma:tma /mnt/tma && chmod 700 /mnt/tma`(`tmb`も同様)。ext4ボリューム自身の権限なので一度直せば永続する
- **恒久修正**: `scripts/format-ssds.sh`に`mkfs`直後の一時マウント→`chown`/`chmod`→アンマウントの手順を追加し、次回以降フォーマットし直してもこの問題が再発しないようにした

## 17. Time Machine初回バックアップ開始(2026-12-13)

`tma`を宛先として、このMacからの初回バックアップが開始した。「1.99TB以上のディスクを推奨」という警告が出たが、内蔵ストレージ容量に対する一般的な目安でしかなく実害はないと判断して無視して進めた。

## 18. hertzがファームウェアクラッシュ後に復帰しない件(2026-12-16)

`brcmf_fw_crashed`後にhostapdを自動で再起動させるudevルール(`ENV{SYSTEMD_WANTS}+="hostapd.service"`)を入れていたが、2026-12-15 19:11のクラッシュ後もhostapdは止まったままだった(wlan0自体は約1秒で復活していた)。

- **原因**: `services.udev.extraRules`は`99-local.rules`の先頭に書かれ、同じファイルの後ろの方にNixOSのscripted networkingが`KERNEL=="wlan0", ENV{SYSTEMD_WANTS}="network-addresses-wlan0.service"`(`+=`ではなく`=`)を追記していた。こちらが後から実行されるので、`hostapd.service`が上書きで消えていた(`udevadm info /sys/class/net/wlan0`で`SYSTEMD_WANTS=network-addresses-wlan0.service`だけになっているのを確認)
- **恒久修正**: ルールを`services.udev.packages`経由の別ファイル`99-zz-hostapd-wlan0.rules`に移し、`99-local.rules`より後に評価されるようにした(`wifi-ap.nix`)。`udevadm test --action=add /sys/class/net/wlan0`で`SYSTEMD_WANTS=network-addresses-wlan0.service hostapd.service`になることを確認済み

## 19. まだやっていないこと

1. `tmb`側(もう一台のMac用)の初回バックアップ設定
2. (将来)`~/dotfiles`への本統合: `hosts/einstein`をdebbyと同じ形(`default.nix` + `packages.nix`分離)に整理して`flake.nix`に`nixosConfigurations.einstein`を追加
