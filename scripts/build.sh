#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
upstream=upstream/rime-ice
output=dist/Rime
archive=dist/rime-config.zip

if [[ ! -f "$upstream/rime_ice.schema.yaml" ]]; then
    echo '请先执行 git submodule update --init --recursive' >&2
    exit 1
fi

for tool in zip unzip; do
    command -v "$tool" >/dev/null || { echo "缺少命令 $tool" >&2; exit 1; }
done

# zip 会保留旧包内未被覆盖的文件，每次从空目录和新压缩包开始。
rm -rf -- dist/Rime
rm -f -- dist/rime-config.zip
mkdir -p "$output/build"

cp -R "$upstream"/{cn_dicts,en_dicts,lua,opencc} "$output/"
cp "$upstream"/{LICENSE,custom_phrase.txt} "$output/"
for file in "$upstream"/*.yaml; do
    case "${file##*/}" in
        recipe.yaml|double_pinyin*.yaml|t9.schema.yaml|squirrel.yaml|symbols_caps_v.yaml)
            continue ;;
    esac
    cp "$file" "$output/"
done

# Git 不跟踪空目录。只复制未被 Git 忽略的文件，包括尚未提交的补丁。
if [[ -d custom ]]; then
    git ls-files -z --cached --others --exclude-standard -- custom/ |
        while IFS= read -r -d '' file; do
            [[ -f "$file" ]] || continue
            target="$output/${file#custom/}"
            # 保留上游表头和短语，个人文件只写制表符分隔的词条。
            if [[ "$file" == custom/custom_phrase.txt ]]; then
                [[ -z "$(tail -c 1 "$target")" ]] || printf '\n' >> "$target"
                cat "$file" >> "$target"
                continue
            fi
            mkdir -p "$(dirname "$target")"
            cp "$file" "$target"
        done
fi

for name in default.yaml rime_ice.schema.yaml rime_ice.dict.yaml; do
    [[ -s "$output/$name" ]] || { echo "文件缺失或为空 $name" >&2; exit 1; }
done

(cd "$output" && zip -qr ../rime-config.zip .)
unzip -tq "$archive"
echo "构建完成 $archive"
