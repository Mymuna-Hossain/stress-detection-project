
from pathlib import Path
import pandas as pd

dataset_folder = Path("dataset")

csv_files = list(dataset_folder.rglob("*.csv"))

if not csv_files:
    print("No CSV files found in the dataset folder.")
    print("Dataset folder location:")
    print(dataset_folder.resolve())

else:
    for file in csv_files:
        print("\n" + "=" * 50)
        print("File:", file.name)

        try:
            df = pd.read_csv(file)

            print("Shape:", df.shape)
            print("Columns:", df.columns.tolist())
            print("\nFirst 5 rows:")
            print(df.head())

        except Exception as error:
            print("Error reading file:", error)
