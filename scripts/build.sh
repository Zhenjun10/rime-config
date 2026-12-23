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

for tool in zip unzip awk; do
    command -v "$tool" >/dev/null || { echo "缺少命令 $tool" >&2; exit 1; }
done

# 只注册新增词库。override 紧跟字表，其余扩展排在上游词库之后。
list_personal_tables() {
    local file table
    for file in "$output"/cn_dicts/*.dict.yaml; do
        [[ -f "$file" ]] || continue
        table=${file#"$output/"}
        [[ -f "$upstream/$table" ]] && continue
        printf '%s\n' "${table%.dict.yaml}"
    done
}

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

dict="$output/rime_ice.dict.yaml"
list_personal_tables | awk '
    FILENAME == "-" && $0 == "cn_dicts/override" { override = 1; next }
    FILENAME == "-" { names[++n] = $0; next }
    /^import_tables:/ { imports = 1 }
    imports && $1 == "-" { seen[$2] = 1 }
    imports && /^\.\.\./ {
        for (i = 1; i <= n; i++)
            if (!seen[names[i]]) print "  - " names[i]
        imports = 0
        done = 1
    }
    { print }
    imports && $1 == "-" && $2 == "cn_dicts/8105" && override {
        print "  - cn_dicts/override"
        override = 0
    }
    END { if (override || (n && !done)) exit 1 }
' - "$dict" > "$dict.tmp" || { echo "无法注册个人词库，请检查 $dict" >&2; exit 1; }
mv "$dict.tmp" "$dict"

for name in default.yaml rime_ice.schema.yaml rime_ice.dict.yaml; do
    [[ -s "$output/$name" ]] || { echo "文件缺失或为空 $name" >&2; exit 1; }
done

(cd "$output" && zip -qr ../rime-config.zip .)
unzip -tq "$archive"
echo "构建完成 $archive"
