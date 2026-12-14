#!/bin/bash

#############################################
## prevent running by root/sudo for security concern
if [[ $(id -u) -eq 0 ]];
then
	echo "[$(basename "${BASH_SOURCE[0]}")] ERROR: prevent running by root/sudo"
	echo "[$(basename "${BASH_SOURCE[0]}")] ERROR: you should not using root/sudo to run this application"
	exit
fi
#############################################


#############################################
## env settings
CURRENTDIR="$(readlink -f . )"

if [[ -n "$1" ]];
then
    APPDIR="$(readlink -f "$1")"
else
    APPDIR="$CURRENTDIR"
fi

if [[ ! -f "$APPDIR"/AppRun ]];
then
    echo "cannot find AppRun under current directory." >&2
    echo "please cd to your APPDIR then run this command," >&2
    echo "or place you APPDIR path after this command." >&2
    echo ""
    echo "Usage: kpapp-output-project.sh \$YOUR_APPDIR_PATH(default using current directory)" >&2
    echo ""
    exit 1
fi
#############################################

if [ -n "$KPAPP_NAME" ];
then
    echo "KPAPP_NAME=$KPAPP_NAME" > "temp_var.config"
elif [ -f "temp_var.config" ];
then
    source "temp_var.config"
    echo "load from temp_var.config, KPAPP_NAME=$KPAPP_NAME"
elif (ls "$APPDIR"/usr/share/metainfo/*.appdata.xml 2>/dev/null)
then
    KPAPP_NAME=$(grep -zo "<provides>.*</provides>" "$APPDIR"/usr/share/metainfo/*.appdata.xml |grep "<binary>" -a|sed 's/^.*<binary>//'|sed 's/<\/binary>.*$//')
    echo "use default binary name from appdata.xml under "$APPDIR"/usr/share/metainfo/, KPAPP_NAME=$KPAPP_NAME"
elif (ls "$APPDIR"/*.appdata.xml 2>/dev/null)
then
    KPAPP_NAME=$(grep -zo "<provides>.*</provides>" "$APPDIR"/*.appdata.xml |grep "<binary>" -a|sed 's/^.*<binary>//'|sed 's/<\/binary>.*$//')
    echo "use default binary name from appdata.xml under "$APPDIR"/, KPAPP_NAME=$KPAPP_NAME"
fi

if [ -z "$KPAPP_NAME" ];
then
    echo "project name \$KPAPP_NAME not set, plsease specify a project name and run this script."
    echo "for example:"
    echo "KPAPP_NAME=YourProjectName kpapp-output-project.sh"
    exit 1
fi

RETURN_NUMBER="y"

if [ -e "$CURRENTDIR/output/" ];
then
    read -p "${CURRENTDIR}/output/ exists, remove it?[y/u/N]:" RETURN_NUMBER
    case $RETURN_NUMBER in
        y| Y| yes| YES)
            RETURN_NUMBER="y"
            rm -rfv "${CURRENTDIR}/output/"
            ;;
        u| U| update)
            RETURN_NUMBER="u"
            echo "Will only update files in output directory."
            ;;
        *)
            RETURN_NUMBER="n"
            echo "No action was taken." >&2
            exit 1
            ;;
    esac
fi

if [[ $RETURN_NUMBER == "u" ]];
then
    for i in "${CURRENTDIR}/output/opt"/*;
    do
        if [[ "$(basename "$i")" != "${KPAPP_NAME}" ]];
        then
            rm -rf "$i"
        fi
    done
fi


if [[ $RETURN_NUMBER != "n" ]];
then
    mkdir -p "${CURRENTDIR}/output/"
    cat << EOF > "${CURRENTDIR}/output/AppRun"
#!/bin/bash

#############################################
## env settings
SELF=\$(readlink -f "\$0")
HERE=\${SELF%/*}
#############################################

KPAPP_NAME="$KPAPP_NAME" \\
LANG=\$LANG \\
APPIMAGE=\$APPIMAGE \\
APPDIR=\$APPDIR \\
OWD=\$OWD \\
ARGV0=\$ARGV0 \\
"\$HERE"/opt/"$KPAPP_NAME"/kpapp_script/main.sh "\$@"
EOF

    chmod 0755 "${CURRENTDIR}/output/AppRun"
    mkdir -p "${CURRENTDIR}/output/opt/${KPAPP_NAME}"
    mkdir -p "${CURRENTDIR}/output/usr/bin"
    mkdir -p "${CURRENTDIR}/output/usr/share/applications"
    mkdir -p "${CURRENTDIR}/output/usr/share/metainfo"
    mkdir -p "${CURRENTDIR}/output/usr/share/pixmaps"

    cp -ruv "${APPDIR}"/usr/bin "${CURRENTDIR}/output/usr"

    if [[ -d "${APPDIR}/opt/${KPAPP_NAME}" ]];
    then
        echo "${APPDIR}/opt/${KPAPP_NAME}"
        echo "copy to -->"
        echo "${CURRENTDIR}/output/opt/${KPAPP_NAME}"
        cp -ruv "${APPDIR}/opt/${KPAPP_NAME}"/* "${CURRENTDIR}/output/opt/${KPAPP_NAME}/"
    elif [[ -d "${APPDIR}/opt/kpapp" ]];
    then
        echo "${APPDIR}/opt/kpapp"
        echo "copy to -->"
        echo "${CURRENTDIR}/output/opt/${KPAPP_NAME}"
        cp -ruv "${APPDIR}/opt/kpapp"/* "${CURRENTDIR}/output/opt/${KPAPP_NAME}/"
    else
        echo "Failed to copy." >&2
        echo "Cannot find ${APPDIR}/opt/kpapp or ${APPDIR}/opt/${KPAPP_NAME}" >&2
    fi

    APPDATA_XML0="$(ls -- "$APPDIR"/*.appdata.xml 2>/dev/null)"
    APPDATA_XML1="$(ls -- "$APPDIR"/usr/share/metainfo/*.appdata.xml 2>/dev/null)"
    if [[ -n "$APPDATA_XML0" ]] && [[ -n "$APPDATA_XML1" ]];
    then
        if diff "$APPDATA_XML0" "$APPDATA_XML1";
        then
            cp -uv "$APPDATA_XML0" "$CURRENTDIR"/output/usr/share/metainfo/ 
        else
            echo "both $APPDATA_XML0 and $APPDATA_XML1 exist but have different content, cannot guess *.appdata.xml file. please delete one of them, or change both files to the same content."
            exit 1
        fi
    elif [[ -n "$APPDATA_XML0" ]];
    then
        cp -uv "$APPDATA_XML0" "$CURRENTDIR"/output/usr/share/metainfo/ 
    elif [[ -n "$APPDATA_XML1" ]];
    then
        cp -uv "$APPDATA_XML1" "$CURRENTDIR"/output/usr/share/metainfo/ 
    else
        echo "cannot find *.appdata.xml file."
        exit 1
    fi
    
    DESKTOP_FILE0="$(ls -- "$APPDIR"/*.desktop 2>/dev/null)"
    DESKTOP_FILE1="$(ls -- "$APPDIR"/usr/share/applications/*.desktop 2>/dev/null)"
    if [[ -n "$DESKTOP_FILE0" ]] && [[ -n "$DESKTOP_FILE1" ]];
    then
        if diff "$DESKTOP_FILE0" "$DESKTOP_FILE1";
        then
            cp -uv "$DESKTOP_FILE0" "$CURRENTDIR"/output/usr/share/applications/ 
            ln -sf usr/share/applications/"$(basename "$DESKTOP_FILE0")" "$CURRENTDIR"/output/"$(basename "$DESKTOP_FILE0")"
        else
            echo "both $DESKTOP_FILE0 and $DESKTOP_FILE1 exist but have different content, cannot guess *.desktop file. please delete one of them, or change both files to the same content."
            exit 1
        fi
    elif [[ -n "$DESKTOP_FILE0" ]];
    then
        cp -uv "$DESKTOP_FILE0" "$CURRENTDIR"/output/usr/share/applications/
        ln -sf usr/share/applications/"$(basename "$DESKTOP_FILE0")" "$CURRENTDIR"/output/"$(basename "$DESKTOP_FILE0")"
    elif [[ -n "$DESKTOP_FILE1" ]];
    then
        cp -uv "$DESKTOP_FILE1" "$CURRENTDIR"/output/usr/share/applications/
        ln -sf usr/share/applications/"$(basename "$DESKTOP_FILE1")" "$CURRENTDIR"/output/"$(basename "$DESKTOP_FILE1")"
    else
        echo "cannot find *.desktop file."
        exit 1
    fi

    ICON_WITHOUT_EXT="$(grep "Icon=" "$CURRENTDIR"/output/*.desktop)"
    ICON_WITHOUT_EXT="${ICON_WITHOUT_EXT#"${ICON_WITHOUT_EXT%%[![:space:]]*}"}"
    ICON_WITHOUT_EXT="${ICON_WITHOUT_EXT%"${ICON_WITHOUT_EXT##*[![:space:]]}"}"
    ICON_WITHOUT_EXT="${ICON_WITHOUT_EXT#Icon=}"
    ICON_WITH_EXT0="$(ls -- "$APPDIR"/*.png 2>/dev/null)"
    ICON_WITH_EXT1="$(ls -- "$APPDIR"/usr/share/pixmaps/*.png 2>/dev/null)"
    if [[ -z "$ICON_WITHOUT_EXT" ]];
    then
        echo "cannot find \"Icon=\" in $APPDIR/output/*.desktop"
        echo "cannot verify icon file name"
        exit 1
    fi

    if [[ -n "$ICON_WITH_EXT0" ]];
    then
        cp -uv "$ICON_WITH_EXT0" "$CURRENTDIR"/output/usr/share/pixmaps/"$ICON_WITHOUT_EXT".png
        ln -sf usr/share/pixmaps/"$ICON_WITHOUT_EXT".png "$CURRENTDIR"/output/"$ICON_WITHOUT_EXT".png
    elif [[ -n "$ICON_WITH_EXT1" ]];
    then
        cp -uv "$ICON_WITH_EXT1" "$CURRENTDIR"/output/usr/share/pixmaps/"$ICON_WITHOUT_EXT".png
        ln -sf usr/share/pixmaps/"$ICON_WITHOUT_EXT".png "$CURRENTDIR"/output/"$ICON_WITHOUT_EXT".png
    else
        echo "cannot find *.png file."
        exit 1
    fi

    ln -sfv ../../opt/"${KPAPP_NAME}"/kpapp_script/main.sh "${CURRENTDIR}/output/usr/bin/${KPAPP_NAME}"

    #required by appimagetool
    chmod -R a+rX "${CURRENTDIR}/output"
fi

