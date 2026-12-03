# RT-HMP: A Modular and Extensible Framework for Real-Time Human Motion Prediction

Official repository for the paper **"RT-HMP: A Modular and Extensible Framework for Real-Time Human Motion Prediction"**, published in *IEEE Robotics and Automation Letters* (vol. 11, no. 11, pp. 13207-13214, Nov. 2026, DOI: [`10.1109/LRA.2026.3737043`](https://doi.org/10.1109/LRA.2026.3737043)).

**RT-HMP** is a modular ROS 2 and Python framework for integrating full-body Human Motion Prediction (HMP) into real-time human-robot collaboration (HRC) and intelligent robotic systems. The architecture decouples perception, deep-learning motion forecasting, and downstream decision-making into three stages:

1. **Pose Adaptation**: converts heterogeneous human motion streams (such as Xsens MVN motion capture suits fused with RGB-D cameras) into a standardized SMPL kinematic representation, including online bone-length calibration (`xsens2smpl` and `xsens2smplCorrector`).
2. **Model-Agnostic HMP Interface**: exposes a unified Python abstraction (`rt_hmp_utils`) and a low-latency C++/pybind11 ROS 2 node (`rt_human_motion_predictor`) capable of running arbitrary HMP backbones (`HRI`, `AUXFORMER`, `PVRED`, `DMGNN`, and `ZERO` baseline) in rotation or 3D joint-position space.
3. **Prediction Aggregation and Task Triggering**: fuses overlapping multi-horizon forecasts over time with horizon-aware weighting and uncertainty filtering (`rt_hmp_experiment`) to generate reliable, proactive robot task triggers.

---

## Repository Structure

This meta-repository provides the Dockerized ROS 2 Humble environment and links all core packages as Git submodules:

| Path | Submodule | Description | License |
| :--- | :--- | :--- | :--- |
| `volume/src/hmp_utils` | [`hmp_utils`](https://github.com/MichaelVanuzzo/hmp_utils) | SMPL/H36M forward kinematics, rotation conversions, and pose utilities | AGPL-3.0 |
| `volume/src/rt_hmp_utils` | [`rt_hmp_utils`](https://github.com/MichaelVanuzzo/rt_hmp_utils) | Model-agnostic Python interface and wrappers for [`rt-hmp-hri`](https://github.com/MichaelVanuzzo/rt-hmp-hri), [`rt-hmp-auxformer`](https://github.com/MichaelVanuzzo/rt-hmp-auxformer), [`rt-hmp-pvred`](https://github.com/MichaelVanuzzo/rt-hmp-pvred), [`rt-hmp-dmgnn`](https://github.com/MichaelVanuzzo/rt-hmp-dmgnn), and `ZERO` | AGPL-3.0 (models retain upstream licenses) |
| `volume/ros-ws/src/rt_hmp_interfaces` | [`rt_hmp_interfaces`](https://github.com/MichaelVanuzzo/rt_hmp_interfaces) | Custom ROS 2 `HumanPose` message and Xsens-to-SMPL conversion/calibration nodes | Apache-2.0 |
| `volume/ros-ws/src/rt_human_motion_predictor` | [`rt_human_motion_predictor`](https://github.com/MichaelVanuzzo/rt_human_motion_predictor) | Real-time C++/pybind11 ROS 2 HMP node bridging ROS streams and `rt_hmp_utils` | Apache-2.0 |
| `volume/ros-ws/src/pose-prediction-launch` | [`pose-prediction-launch`](https://github.com/MichaelVanuzzo/pose-prediction-launch) | Launch files for SMPL pose adaptation (`xsens2smpl.launch.py`) and all 5 HMP backbones (`pose_prediction.launch.py`) | Apache-2.0 |
| `volume/ros-ws/src/pose-estimation` | [`pose-estimation`](https://github.com/MichaelVanuzzo/pose-estimation) | Multi-sensor human skeleton tracking suite (Xsens MVN, Azure Kinect, AprilTag detection, and `skeleton_aligner`) | Apache-2.0 / MIT |
| `volume/ros-ws/src/pose-estimation-launch` | [`pose-estimation-launch`](https://github.com/MichaelVanuzzo/pose-estimation-launch) | Launch and configuration files for live multi-sensor acquisition, calibration, and ROS 2 bag recording/replay | Apache-2.0 |
| `volume/ros-ws/src/rt-hmp-experiment` | [`rt-hmp-experiment`](https://github.com/MichaelVanuzzo/rt-hmp-experiment) | Temporal prediction aggregation, spatial uncertainty gating, and proactive HRC box-reaching controller | Apache-2.0 |

For offline extraction of `HumanPose` trajectories and trigger events from ROS 2 bags into NumPy/CSV/JSON datasets, see the companion standalone repository [`ros2_unbag_hmp`](https://github.com/MichaelVanuzzo/ros2_unbag_hmp).

---

## Prerequisites

- Ubuntu 22.04 / 24.04 (Linux x86_64)
- Docker Engine (`>= 20.10`) and Docker Compose v2 (`docker compose version`)
- NVIDIA GPU + [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) for GPU-accelerated inference
- *(Optional, for live Xsens MVN streaming only)*: Movella/Xsens **MT Software Suite (`2022.2` Linux x64)** from [xsens.com/software-downloads](https://www.xsens.com/software-downloads). Not required for running the HMP models, SMPL conversion, `rt_hmp_experiment`, or ROS 2 bag replay.

---

## Installation and Docker Setup

### 1. Clone the repository with all submodules

```bash
git clone --recursive https://github.com/MichaelVanuzzo/rt-hmp.git
cd rt-hmp
```

### 2. *(Optional)* Add Xsens MT Software Suite for live suit streaming

If you intend to stream live data from an Xsens MVN suit (`xsens_mvn_driver` and `hiros_mvn_converter`), place the downloaded Linux archive (`MT_Software_Suite_linux-x64_2022.2_*.tar.gz`) inside `volume/lib/` before running `./setup.sh`.

### 3. Run host setup and build the Docker image

```bash
./setup.sh
./build.sh
```

`./setup.sh` verifies Docker Compose v2, initializes submodules if needed, downloads the Azure Kinect SDK `.deb` packages into `volume/lib/k4a/`, and extracts the optional Xsens SDK if present in `volume/lib/`. `./build.sh` then builds the `rt-hmp:latest` image (ROS 2 Humble + PyTorch + `hmp_utils` + `rt_hmp_utils` + ROS dependencies).

### 4. Launch the container and build the ROS 2 workspace

Start (or attach a new terminal to) the running container:

```bash
./launch.sh
```

Inside the container (`/volume/ros-ws`):

```bash
# Full build (when Xsens MT Software Suite was installed):
colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release

# Or, if building without the optional Xsens MT Software Suite:
colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release \
  --packages-skip xsens_mvn_driver hiros_mvn_converter

source /volume/ros-ws/install/setup.bash
```

To stop and remove the container from the host when finished:

```bash
./stop.sh
```

---

## Pre-trained Model Checkpoints

The zero-velocity baseline (`ZERO`) requires no external weights and runs out of the box.

The learned HMP backbones evaluated in the paper (`HRI`, `AUXFORMER`, `PVRED`, and `DMGNN`) were trained on the **AMASS** dataset (`25 Hz`, SMPL body model). Because AMASS licensing terms prohibit public redistribution of derived assets without prior license verification, pre-trained checkpoints and SMPL body model files are not stored directly in Git:

1. Register and accept the dataset license terms on the official [AMASS website](https://amass.is.tue.mpg.de/) (and [SMPL website](https://smpl.is.tue.mpg.de/) if needed).
2. Request access to the pre-trained RT-HMP checkpoints by emailing **Michael Vanuzzo** at `michaelvanuzzo@gmail.com` or `michael.vanuzzo@phd.unipd.it` from the email address associated with your registration.
3. Place the downloaded checkpoints inside `volume/weights/` (mounted at `/volume/weights/` inside the container) and update the checkpoint path fields in the YAML configuration files under `/volume/src/rt_hmp_utils/rt_hmp_utils/hmp_processors/<MODEL>/real_time/config_amass_25.yaml` (or pass a custom YAML file via `config_file_path:=/volume/weights/<your_config>.yaml` at launch time), then reinstall `rt_hmp_utils` if you edited files inside `/volume/src/rt_hmp_utils`:
   ```bash
   pip install --no-deps /volume/src/rt_hmp_utils/
   ```

---

## Running the RT-HMP Pipeline

Open multiple terminals attached to the container by running `./launch.sh` in each terminal.

### 1. Pose Source (Live Sensors or ROS 2 Bag Replay)

Replay a recorded experiment bag with simulated clock:

```bash
ros2 bag play /path/to/bag --clock \
  --topics /pose_estimation/xsens/mvn/suit0/skeleton \
           /pose_estimation/correction_factor \
           /tf /tf_static
```

*(For live Xsens MVN + Azure Kinect acquisition and AprilTag detection, see [`pose-estimation-launch/README.md`](https://github.com/MichaelVanuzzo/pose-estimation-launch)).*

### 2. Pose Adaptation (Xsens to SMPL)

```bash
ros2 launch pose_prediction_launch xsens2smpl.launch.py
```

During live operation with an RGB-D reference skeleton, trigger online bone-length calibration once the operator stands in view:

```bash
ros2 service call /pose_estimation/start_computing_correction std_srvs/srv/Empty "{}"
```

### 3. Real-Time Motion Prediction

Select any supported HMP processor (`smpl_hri_model_predictor`, `smpl_auxformer_model_predictor`, `smpl_pvred_model_predictor`, `smpl_dmgnn_model_predictor`, or `smpl_zero_model_predictor`):

```bash
ros2 launch pose_prediction_launch pose_prediction.launch.py \
  processor_launch_file:=smpl_hri_model_predictor
```

*(Note: on models using `torch.compile`, the first inference call performs one-time JIT compilation before reaching steady-state real-time latency).*

### 4. Prediction Aggregation, HRC Task Triggering, and Visualization

```bash
# Complete RT-HMP controller (temporal aggregation + spatial uncertainty gating):
ros2 launch rt_hmp_experiment hmp_overwrite_time.launch.py

# Ablation without temporal aggregation (RT-HMP w/o Agg):
ros2 launch rt_hmp_experiment hmp_overwrite_time.launch.py enable_aggregation:=false

# Pose-estimation-only baseline (PE):
ros2 launch rt_hmp_experiment overwrite_time.launch.py

# RViz2 3D visualization (skeletons, forecasted trajectories, and target boxes):
ros2 launch rt_hmp_experiment rviz2.launch.py
```

---

## Standalone Python Interface

`rt_hmp_utils` can also be used directly from Python without ROS 2:

```python
import numpy as np
from rt_hmp_utils import HmpModels, HumanMotionPredictor

predictor = HumanMotionPredictor(
    hmp_model=HmpModels.ZERO,
    hmp_model_config_file_path="/volume/src/rt_hmp_utils/rt_hmp_utils/hmp_processors/ZERO/config_amass.yaml",
    apply_root_rotation=True,
)

# Input: 50 frames x 24 SMPL joints (axis-angle) + root translation
rots = np.zeros((50, 24, 3), dtype=np.float64)
trans = np.zeros((50, 1, 3), dtype=np.float64)

pred_pose, pred_trans = predictor.hmp_processing_callback(rots, trans)
```

---

## Citation

If you use **RT-HMP** or any of its modules in your research, please cite:

```bibtex
@article{vanuzzo2026rthmp,
  title   = {RT-HMP: A Modular and Extensible Framework for Real-Time Human Motion Prediction},
  author  = {Vanuzzo, Michael and Amadio, Fabio and Guidolin, Mattia and Ivaldi, Serena and Reggiani, Monica},
  journal = {IEEE Robotics and Automation Letters},
  volume  = {11},
  number  = {11},
  pages   = {13207--13214},
  month   = {nov},
  year    = {2026},
  doi     = {10.1109/LRA.2026.3737043}
}
```

---

## Contact

For questions, checkpoint requests, or collaborations:
- **Michael Vanuzzo**: `michaelvanuzzo@gmail.com` / `michael.vanuzzo@phd.unipd.it`

## License

This repository (along with [`hmp_utils`](https://github.com/MichaelVanuzzo/hmp_utils) and [`rt_hmp_utils`](https://github.com/MichaelVanuzzo/rt_hmp_utils)) is licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)**; see [LICENSE](LICENSE). Individual ROS 2 and model submodules retain their respective licenses (`Apache-2.0`, `MIT`, or upstream academic licenses) as documented in each submodule's `LICENSE` file.
