# Smart Soil & Water Analyzer

3rd-year mini-project at ISET Charguia: a prototype that reads soil parameters and suggests which crops fit.

## Architecture

- **ESP32** collects the soil measurements and sends them over MQTT.
- **Raspberry Pi 4** runs a FastAPI backend that receives the data, stores it and runs the analysis.
- **Random Forest model**, trained on Google Colab and run on the Pi, recommends crops from the soil values.
- **Flutter app** where the user enters the sample details (pH, conductivity, soil type, the crop they have in mind) and gets a report. There are two versions, described [below](#what-is-in-this-repository).

## Limitations

The model was trained on simulated and synthetic data, so this is a way to test the approach, not a tool to make real farming decisions with. Early research also showed that pH and conductivity alone aren't enough to choose a crop. Climate, drainage and lab tests still matter.

## Tech

IoT, ESP32, Raspberry Pi, MQTT, Flutter, FastAPI, machine learning.

## Acknowledgements

Thanks to our supervisor Sami Younsi, and to Mourad Azefzef and Mahdi Bousnina, who built this project with me.

## What is in this repository

| Folder | Content |
|---|---|
| `app/` | Standalone Flutter app. It gives a simple reading of the pH and conductivity and keeps a history. It does not recommend crops |
| `app_api_client/` | Flutter app made to work with the FastAPI backend. Its report has sections for soil condition, nutrient status, suitable crops and advice. It shows demo data by default (`useMockData = true` in `lib/main.dart`) |

The ESP32 firmware, the FastAPI backend and the trained model are not included yet.

To run either app: `flutter pub get`, then `flutter run` inside its folder.
