#!/bin/bash

if [[ -f "input-info.temp" ]];
then
    source input-info.temp
else
    cat << 'EOF' > "input-info.temp"
#用于在命令行执行的命令名
COMMAND=""

#游戏厂商的品牌名
BRAND_ENG=""

#（选填）游戏厂商的品牌名（当地语言）
BRAND_OFFICIAL=""

#游戏的全称，可包含副标题
GAME_LONG_NAME=""

#游戏的语言，无论输入"ja"还是"ja_JP.UTF-8"，都只会取首两字符"ja"
GAME_LANG=""

#游戏的主页
WEBSITE_HOMEPAGE=""

#游戏产品的截图
SCREENSHOT1=""
SCREENSHOT2=""
SCREENSHOT3=""

#游戏的短描述
SUMMARY=""

#游戏的分类，例如"Game;Advanture;"、"Game;Adult;"
CATEGORIES=""
EOF
    echo "找不到input-info.temp文件，已生成初始文件，请打开该文件填写相关资料。"
    exit 1
fi


##################################################

if [[ -z "$COMMAND" || -z "$BRAND_ENG" || -z "$GAME_LONG_NAME" || -z "$WEBSITE_HOMEPAGE" || -z "$SCREENSHOT1" || -z "$CATEGORIES" ]];
then
    echo "some variables was not set." >&2
    exit 1
fi

if [[ -z "$BRAND_OFFICIAL" ]];
then
    BRAND_OFFICIAL="$BRAND_ENG"
fi
if [[ -z "$GAME_LANG" ]];
then
    GAME_LANG="en"
fi

#去除前空格
ID_PREFIX="${WEBSITE_HOMEPAGE#"${WEBSITE_HOMEPAGE%%[![:space:]]*}"}"
#去除后空格
ID_PREFIX="${ID_PREFIX%"${ID_PREFIX##*[![:space:]]}"}"
#去除http://和https://
ID_PREFIX="${ID_PREFIX#http*://}"
#去除www.
ID_PREFIX="${ID_PREFIX#www\.}"
#转换github.com/username地址
regex='^github.com/([^/]+)/'
if [[ "$ID_PREFIX" =~ $regex ]];
then
    temp_username="${BASH_REMATCH[1]}"
    ID_PREFIX="${ID_PREFIX/github.com\/$temp_username\//$temp_username.github.io\/}"
fi
#去除除了网站之外的其余部分
ID_PREFIX="${ID_PREFIX%%/*}"
#将所有“-”替换成“_”
ID_PREFIX="${ID_PREFIX//-/_}"
#倒转单词顺序
ID_PREFIX="$(echo "$ID_PREFIX"|tr "." "\n"|tac|tr "\n" "."|sed 's/.$//')"

# 所有字母小写，不包含任何符号
COMMAND="$(echo $COMMAND | tr '[:upper:]' '[:lower:]' | tr -dc '[:alnum:]')"
# 所有字母小写，不包含任何符号
BRAND_ENG_LOWERCASE="$(echo $BRAND_ENG | tr '[:upper:]' '[:lower:]' | tr -dc '[:alnum:]')"
# 只有第一个字母是大写
BRAND_ENG_FIRSTUPPER="${BRAND_ENG_LOWERCASE^}"
# 只提取首两个字母
GAME_LANG="${GAME_LANG:0:2}"
GAME_LANG="${GAME_LANG,,}"

if [[ -z "$SUMMARY" ]];
then
    if [[ "$BRAND_ENG" != "$BRAND_ENG_LOWERCASE" ]];
    then
        SUMMARY="An application provided by ${BRAND_ENG}"
    else
        SUMMARY="An application provided by ${BRAND_ENG_FIRSTUPPER}"
    fi
fi
# 要求首字母大写
SUMMARY="${SUMMARY^}"

str="${CATEGORIES: -1}"
if [[ "$str" != ";" ]] && [[ -n "$str" ]];
then
    CATEGORIES="${CATEGORIES};"
fi

# 去除副标题，只截取主标题
regex='^([^~～—[:space:]]*)'
if [[ "$GAME_LONG_NAME" =~ $regex ]];
then
    GAME_SHORT_NAME="${BASH_REMATCH[1]}"
else
    GAME_SHORT_NAME="$GAME_LONG_NAME"
fi
unset regex

OUT_DESKTOP="./${ID_PREFIX}.${BRAND_ENG_LOWERCASE}_${COMMAND}.desktop"
OUT_APPDATA="./${ID_PREFIX}.${BRAND_ENG_LOWERCASE}_${COMMAND}.appdata.xml"


##############################################################33

cat << EOF > "$OUT_DESKTOP"
#!/usr/bin/env xdg-open
[Desktop Entry]
Version=1.0
Type=Application

Name=${BRAND_ENG_FIRSTUPPER}-${COMMAND}
EOF

if [[ -n "$GAME_SHORT_NAME" && -n "$GAME_LANG" && "$GAME_LANG" != "en" ]];
then
    echo "Name[$GAME_LANG]=$GAME_SHORT_NAME" >> "$OUT_DESKTOP"
fi

cat << EOF >> "$OUT_DESKTOP"
Comment=${SUMMARY}
Categories=${CATEGORIES}

Icon=${BRAND_ENG_LOWERCASE}-${COMMAND}
Exec=${BRAND_ENG_LOWERCASE}-${COMMAND}
Terminal=false

EOF

echo "$OUT_DESKTOP"


############################################################################

cat << EOF > "$OUT_APPDATA"
<?xml version="1.0" encoding="UTF-8"?>
<component type="desktop-application">
  <id>${ID_PREFIX}.${BRAND_ENG_LOWERCASE}_${COMMAND}</id>

  <name>${BRAND_ENG_FIRSTUPPER}-${COMMAND}</name>
EOF


if [[ -n "$GAME_SHORT_NAME" && -n "$GAME_LANG" && "$GAME_LANG" != "en" ]];
then
    echo "  <name xml:lang=\"$GAME_LANG\">$GAME_SHORT_NAME</name>" >> "$OUT_APPDATA"
fi


cat << EOF >> "$OUT_APPDATA"

  <summary>${SUMMARY}</summary>
EOF


cat << EOF >> "$OUT_APPDATA"

  <metadata_license>CC0-1.0</metadata_license>
  <project_license>CC0-1.0</project_license>

  <developer id="${ID_PREFIX}">
    <name>${BRAND_OFFICIAL}</name>
  </developer>

  <description>
    <p>${SUMMARY}</p>
    <p>[${BRAND_OFFICIAL}] ${GAME_LONG_NAME}[$GAME_LANG]</p>
  </description>

  <content_rating type="oars-1.1">
  </content_rating>

  <launchable type="desktop-id">${ID_PREFIX}.${BRAND_ENG_LOWERCASE}_${COMMAND}.desktop</launchable>
  <url type="homepage">${WEBSITE_HOMEPAGE}</url>

  <screenshots>
    <screenshot type="default">
      <image>${SCREENSHOT1}</image>
    </screenshot>
EOF
test -n "${SCREENSHOT2}" && cat << EOF >> "$OUT_APPDATA"
    <screenshot>
      <image>${SCREENSHOT2}</image>
    </screenshot>
EOF
test -n "${SCREENSHOT3}" && cat << EOF >> "$OUT_APPDATA"
    <screenshot>
      <image>${SCREENSHOT3}</image>
    </screenshot>
EOF
cat << EOF >> "$OUT_APPDATA"
  </screenshots>

  <provides>
    <binary>${BRAND_ENG_LOWERCASE}-${COMMAND}</binary>
    <id>${ID_PREFIX}.${BRAND_ENG_LOWERCASE}_${COMMAND}.desktop</id>
  </provides>

</component>

EOF

echo "$OUT_APPDATA"
