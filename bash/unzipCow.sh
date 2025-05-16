#write a bash script that can unzip a Sentinel2 file 
# #!/bin/bash
# # Unzip Sentinel2 file

# Script to unzip a Sentinel-2 file

# **Configuration**
zip_file="/data/eocps011/courses/rsa/rsa03/clumsycow/S2A_MSIL2A_20250426T104651_N0511_R051_T31UES_20250426T160518.SAFE.zip"  # Path to the Sentinel-2 zip file
output_path="/data/eocps011/courses/rsa/rsa03/clumsycow" # Path to where you want to extract the files

# **Functions**

# Function to handle errors and exit
handle_error() {
  echo "Error: $1"
  exit 1
}

# Function to unzip the file
unzip_file() {
  if [ ! -f "$zip_file" ]; then
    handle_error "Zip file not found: $zip_file"
  fi
  echo "Unzipping $zip_file to $output_path"
  unzip "$zip_file" -d "$output_path" || handle_error "Failed to unzip file"
  echo "Unzip complete."
}

# **Main**
# Ensure the output path exists
if [ ! -d "$output_path" ]; then
  mkdir -p "$output_path" || handle_error "Could not create output directory: $output_path"
fi

unzip_file

echo "Sentinel-2 data extraction process complete."
exit 0
