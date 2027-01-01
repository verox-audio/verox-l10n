#!/bin/bash

tmpdir=$( mktemp -d /tmp/check_lang.XXXXX )

DEBUG=0
MASTER="en-US.json"
WARNING=0
TODO=0

if [ "$1" = "todo" ]
then
   echo "create TODO file"
   TODO=1
fi

bold=$(tput bold)
normal=$(tput sgr0)

_debug()
{
   test -z DEBUG && return 0
   test $DEBUG -eq 0 && return 0

   echo "DEBUG: $@"
}

_abort()
{
   echo "ERROR: $@"
   exit 1
}

_warning()
{
   echo "WARNING: $@"
   (( WARNING = WARNING + 1 ))
   _debug "warning count: $WARNING"
}

_todo()
{
   test $TODO -eq 0 && return

   local lang=$1
   local section=$2
   local key=$3
   local issue=$4

   printf '%s\t%s\t%s\t%s\n' "$lang" "$section" "$key" "$issue" >> $todo_rows
}

# write the collected rows as a single markdown table, columns padded to equal width
_write_todo_table()
{
   {
      printf 'Language\tSection\tKey\tIssue\n'
      cat $todo_rows
   } | awk -F'\t' '
      {
         # show each language only once (bold) on the first row of its group
         if (NR > 1) { lang = $1; $1 = ($1 == prev) ? "" : "**" $1 "**"; prev = lang }
         for (i = 1; i <= NF; i++) { cell[NR, i] = $i; if (length($i) > w[i]) w[i] = length($i) }
      }
      END {
         for (r = 1; r <= NR; r++) {
            line = "|"
            for (i = 1; i <= 4; i++) line = line sprintf(" %-" w[i] "s |", cell[r, i])
            print line
            if (r == 1) {
               line = "|"
               for (i = 1; i <= 4; i++) { d = ""; for (j = 0; j < w[i]; j++) d = d "-"; line = line " " d " |" }
               print line
            }
         }
      }' >> $todo_file
}

is_valid_json_file()
{
   local f=$1

   cat $f | jq empty > /dev/null 2>&1
   if [ $? -ne 0 ]
   then
      return 1
   else
      return 0
   fi
}

# compare a translation file with the master file, one line per difference:
#    what<TAB>section<TAB>key
# jq does the whole file in one go; running it for every key took minutes
_compare()
{
   jq -r --slurpfile master $MASTER '
      . as $lang | $master[0] as $en |

      # what the translation lacks
      ( $en | keys_unsorted[] ) as $k |
      if $lang | has($k) | not
      then [ "no_section", $k, "" ]
      else
         ( $en[$k] | keys_unsorted[] ) as $l |
         $lang[$k][$l] as $text |
         if $text == null then [ "missing", $k, $l ]
         elif $text == "" then [ "empty", $k, $l ]
         else empty end
      end
      | @tsv' "$1"

   # and the reverse: what the translation has, but the master file does not
   jq -r --slurpfile master $MASTER '
      . as $lang | $master[0] as $en |

      ( $lang | keys_unsorted[] ) as $k |
      if $en | has($k) | not
      then [ "unknown_section", $k, "" ]
      else
         ( $lang[$k] | keys_unsorted[] ) as $l |
         if $en[$k] | has($l) then empty else [ "unknown", $k, $l ] end
      end
      | @tsv' "$1"
}

# the number of issues ends up in $issues: a return value stops at 255
check_for_missing_keys()
{
   local f=$1
   local lang=$( basename $f .json )
   local name="${bold}$( basename $f )${normal}"
   local what k l
   issues=0

   if [ ! -r $f ]
   then
      _abort "can't open file $f"
   fi

   if ! is_valid_json_file $f
   then
      _abort "not a valid json file: $name"
   fi

   while IFS=$'\t' read -r what k l
   do
      case $what in
         no_section)
            _warning "toplevel key $k not found in $name"
            _todo "$lang" "$k" "(whole section)" "missing"
            (( issues = issues + 1 ))
            ;;
         missing)
            _warning "key $k, sublevel key $l not found in $name"
            _todo "$lang" "$k" "$l" "missing"
            (( issues = issues + 1 ))
            ;;
         empty)
            _warning "key $k, sublevel key $l found, but empty in $name"
            _todo "$lang" "$k" "$l" "empty"
            (( issues = issues + 1 ))
            ;;
         unknown_section)
            echo "ERROR: $name: toplevel $k not found in MASTER"
            ;;
         unknown)
            echo "ERROR: $name: key $k, sublevel key $l not found in MASTER"
            ;;
      esac
   done < <( _compare $f )
}

########################################################################################################################
########################################################################################################################

# do we have jq?
type jq >/dev/null 2>&1
if [ $? -ne 0 ]
then
   _abort "can't find 'jq' executable"
fi

# do we need to create a 'todo' file?
if [ $TODO -eq 1 ]
then
   todo_file=$tmpdir/todo.md
   todo_rows=$tmpdir/todo.rows
   : > $todo_rows
   echo "## TODO missing (sub)keys"                >> $todo_file
   echo                                            >> $todo_file
   echo "> [!WARNING]"                             >> $todo_file
   echo "> This file is generated, do *not* edit!" >> $todo_file
   echo                                            >> $todo_file
   echo                                            >> $todo_file
   echo "The following (sub)keys are missing:"     >> $todo_file
   echo                                            >> $todo_file
fi

# iterate over all files (except master)
for file in $( ls ./*.json | grep -v $MASTER )
do
   echo
   echo "found language file: ${bold}$( basename $file )${normal}"
   check_for_missing_keys $file

   if [ $issues -eq 0 ]
   then
      echo "no issues found!"
      _todo "$( basename $file .json )" "" "" "up to date"
   fi
done

_debug "warning counts: $WARNING"
if [ $WARNING -eq 0 ]
then
   echo
   echo "Everything looks OK!"
else
   echo
   echo "Please fix the warnings..."
fi

if [ $TODO -eq 1 ]
then
   echo
   echo "TODO file created/updated!"
   _write_todo_table
   _debug "tmp TODO file: $todo_file"
   cp $todo_file ./TODO.md
fi

rm -rf $tmpdir

exit 0
