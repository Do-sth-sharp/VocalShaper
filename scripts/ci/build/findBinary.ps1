
param (
    [string]$DirectoryPath
)

# Check if the directory path is provided and exists
if ([string]::IsNullOrWhiteSpace($DirectoryPath) -or
    -not (Test-Path -LiteralPath $DirectoryPath -PathType Container)) {
    exit
}

if ($IsWindows) {
    # Get all .exe, .dll and .vst3 files recursively
    $files = Get-ChildItem -LiteralPath $DirectoryPath -Recurse -File -Include *.exe, *.dll, *.vst3

    # Format the output
    $output = $files | ForEach-Object {
        '"' + $_.FullName + '"'
    }

    # Join the file names with a comma separator
    $joinedOutput = $output -join ","
}
else {
    # Find ELF, Mach-O and Universal Binary files
    $env:BINARY_SEARCH_DIRECTORY = (Resolve-Path -LiteralPath $DirectoryPath).Path

    $joinedOutput = & bash -c '
        first=true

        while IFS= read -r -d "" file_path; do
            file_type=$(file -b "$file_path" 2>/dev/null) || continue

            if [[ "$file_type" =~ ELF ]] ||
               [[ "$file_type" =~ Mach-O ]] ||
               [[ "$file_type" =~ [Uu]niversal[[:space:]]+[Bb]inary ]]; then

                file_path=$(printf "%s" "$file_path" | sed "s:/\{1,\}:/:g")

                if [[ "$first" == true ]]; then
                    first=false
                else
                    printf ","
                fi

                printf "\"%s\"" "$file_path"
            fi
        done < <(find "$BINARY_SEARCH_DIRECTORY" -type f -print0)

        printf "\n"
    '

    Remove-Item Env:BINARY_SEARCH_DIRECTORY
}

# Print the output
Write-Output $joinedOutput
