# centos6-cross-build
Rocky Linux 8 上で、CentOS 6.5 (glibc 2.12) 向け x86_64 クロスコンパイラを crosstool-NG でビルドする Dockerfile 一式。
ビルドはすべてコンテナ内で完結し、ホストには `out/` のみ書き出します（rootless Podman 推奨、`sudo`/`--privileged` 不要）。Coverity はライセンスが必要なため含みません。

## 構成

```text
├── Dockerfile            # Rocky 8 + crosstool-NG でツールチェーンをビルド
├── crosstool-ng.config   # ct-ng defconfig 形式の設定
├── build.sh              # イメージビルド + out/toolchain へ取り出し
├── samples/              # 動作確認用 C++ サンプルと Makefile
├── rpms/                 # CentOS 6.5 の RPM（任意）
└── out/                  # 生成物（ホスト側）
```

## 使い方

```bash
./build.sh                 # Docker を使う場合: ENGINE=docker ./build.sh
make -C samples check      # クロスコンパイルと確認
```

ツールチェーンは `out/toolchain/`、sysroot は `out/toolchain/x86_64-centos6-linux-gnu/sysroot` に置かれます。

### Windows + Podman Desktop

Podman Desktop で Podman machine を起動し、PowerShell でリポジトリのルートからイメージをビルドします。

```powershell
podman build --tag centos6-cross-toolchain:local --file Dockerfile .
```

コンパイラは Linux 用のため、Windows 上で直接実行せず、コンテナ内で使用します。サンプルのビルドと確認は次のように実行できます。

```powershell
$repo = (Get-Location).Path
podman run --rm --volume "${repo}:/work" --workdir /work/samples `
  centos6-cross-toolchain:local make TOOLCHAIN=/opt/x86_64-centos6-linux-gnu check
```

サンプルの生成物はホストの `samples/` に保存されます。この方法では `out/toolchain/` へのコピーは行いません。

## 自分のアプリで使う

`samples/Makefile` を参考に以下を指定します。

```makefile
CROSS_COMPILE ?= /path/to/out/toolchain/bin/x86_64-centos6-linux-gnu-
SYSROOT ?= /path/to/out/toolchain/x86_64-centos6-linux-gnu/sysroot
CFLAGS   += --sysroot=$(SYSROOT)
CXXFLAGS += --sysroot=$(SYSROOT)
LDFLAGS  += --sysroot=$(SYSROOT) -static-libstdc++ -static-libgcc
```

## 動作確認

```bash
file ./app
readelf -h ./app | grep -E 'Class|Machine|Type'
readelf -l ./app | grep interpreter     # /lib64/ld-linux-x86-64.so.2
readelf -d ./app | grep -E 'NEEDED|RPATH|RUNPATH'
objdump -T ./app | grep -oE 'GLIBC(XX)?_[0-9.]+' | sort -uV   # GLIBC_2.12 以下
```

`GLIBC_2.13` 以降が出る場合、sysroot / GCC / リンクライブラリが Rocky 8 側を向いています。

## 注意点

- glibc 2.12 は非常に古く、新しい GCC/binutils との組み合わせにはパッチや調整が必要な場合があります。
  `crosstool-ng.config` のバージョンは crosstool-NG 1.26.0 で選べる範囲に合わせた初期値で、未検証です。
  選択肢が無い場合は `ct-ng menuconfig` → `ct-ng savedefconfig` で調整してください。
- C++ は CentOS 6.5 の libstdc++ に無い `GLIBCXX_*` を要求しないよう、`-static-libstdc++` を使うか ABI 互換構成にします。
- CentOS 6.5 の RPM をホストに展開しないでください。

## 参考

- crosstool-NG: https://crosstool-ng.github.io/docs/configuration/
- GCC `--sysroot`: https://gcc.gnu.org/onlinedocs/gcc/Directory-Options.html
- podman-build: https://docs.podman.io/en/latest/markdown/podman-build.1.html
