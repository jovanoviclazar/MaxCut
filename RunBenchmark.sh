#!/bin/bash

INSTANCE_DIR="Instances"
INSTANCE_PREFIX="/Small"
OUTPUT_DIR="build/results"
EXECUTABLE="./build/MaxCut"

mkdir -p "$OUTPUT_DIR"

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
JSON_FILE="$OUTPUT_DIR/small_benchmark_results.json"

SOLVERS=("brute" "random" "greedy" "gw")
SEEDS=(123 159 235 461 702 863 911 1534 2562 3514 4150 5316 6941 8532 9521)

echo "{" > "$JSON_FILE"
echo "  \"timestamp\": \"$TIMESTAMP\"," >> "$JSON_FILE"
echo "  \"results\": [" >> "$JSON_FILE"

first_entry=true

for solver in "${SOLVERS[@]}"; do
    for instance in "$INSTANCE_DIR$INSTANCE_PREFIX"/*.txt; do
        if [ -f "$instance" ]; then
            filename=$(basename "$instance")
            echo "Running $solver on $INSTANCE_PREFIX/$filename across ${#SEEDS[@]} seeds..."

            costs=()
            times=()
            success=true

            runs_json=""
            first_run=true

            for seed in "${SEEDS[@]}"; do
                output_tmp=$(mktemp)

                start_time=$(date +%s.%N)

                "$EXECUTABLE" -a "$solver" -i "$INSTANCE_PREFIX/$filename" -s "$seed" > "$output_tmp" 2>/dev/null
                exit_code=$?

                end_time=$(date +%s.%N)
                elapsed=$(awk "BEGIN {print $end_time - $start_time}")

                run_success=true
                cut_cost="null"

                if [ $exit_code -ne 0 ]; then
                    success=false
                    run_success=false
                else
                    # The first line of the output is the cut weight.
                    cut_cost=$(head -n 1 "$output_tmp")
                    [[ "$cut_cost" =~ ^[0-9]+(\.[0-9]+)?$ ]] || cut_cost="null"
                    if [ "$cut_cost" != "null" ]; then
                        costs+=("$cut_cost")
                        times+=("$elapsed")
                    fi
                fi

                if [ "$first_run" = true ]; then
                    first_run=false
                else
                    runs_json+=$',\n'
                fi

                runs_json+=$'      {\n'
                runs_json+=$'        "seed": '$seed,$'\n'
                runs_json+=$'        "success": '$([ "$run_success" = true ] && echo "true" || echo "false"),$'\n'
                runs_json+=$'        "cut_cost": '$cut_cost,$'\n'
                runs_json+=$'        "execution_time_seconds": '$elapsed$'\n'
                runs_json+=$'      }'

                rm -f "$output_tmp"
            done

            if [ ${#costs[@]} -gt 0 ]; then
                stats=$(printf "%s\n" "${costs[@]}" | awk '
                    {
                        n++;
                        delta = $1 - mean;
                        mean += delta / n;
                        m2 += delta * ($1 - mean);
                    }
                    END {
                        printf "%.4f %.4f", mean, (n > 1 ? m2 / (n - 1) : 0);
                    }
                ')
                read mean_cost var_cost <<< "$stats"
                time_mean=$(printf "%s\n" "${times[@]}" | awk '{s+=$1} END {print s/NR}')
            else
                mean_cost="null"
                var_cost="null"
                time_mean="null"
            fi

            if [ "$first_entry" = true ]; then
                first_entry=false
            else
                echo "," >> "$JSON_FILE"
            fi

            cat << EOF >> "$JSON_FILE"
    {
      "solver": "$solver",
      "instance": "$filename",
      "overall_success": $([ "$success" = true ] && echo "true" || echo "false"),
      "samples": ${#SEEDS[@]},
      "mean_cut_cost": $mean_cost,
      "variance_cut_cost": $var_cost,
      "mean_execution_time_seconds": $time_mean,
      "runs": [
$runs_json
      ]
    }
EOF
        fi
    done
done

echo "" >> "$JSON_FILE"
echo "  ]" >> "$JSON_FILE"
echo "}" >> "$JSON_FILE"
