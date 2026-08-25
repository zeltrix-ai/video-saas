# Clip SaaS Colab GPU Starter

1. Open <https://colab.research.google.com/>.
2. Choose **File -> Upload notebook** and select
   `Clip_SaaS_Colab_GPU_Starter.ipynb` from this folder.
3. Choose **Runtime -> Change runtime type -> GPU**.
4. In Google Drive, create `MyDrive/Clip_SAAS_Colab/inputs/`.
5. Upload `taxonomy_extracted.json` to `MyDrive/Clip_SAAS_Colab/`.
6. Upload a 10-30 minute test video to the `inputs` folder.
7. Set `VIDEO_FILENAME` in the configuration cell and run cells in order.

The notebook automatically chooses a 2B, 4B, or 8B Qwen3-VL Instruct model
in 4-bit mode according to available GPU memory and falls back to a smaller
model if the selected model does not fit. Large model downloads use Colab's
temporary disk; transcripts and analysis results are saved to Google Drive.

Free Colab is for interactive development and batch experiments. It is not a
permanent web/API server for the SaaS.
