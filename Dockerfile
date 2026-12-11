# Use cached image so build is faster
FROM pdfix/pdf-accessibility-paddle-cache:v0.0.3

# Lets install requirements that could have changed from last time we built the cached image
COPY requirements.txt /usr/paddlex/
RUN pip3 install --no-cache-dir -r requirements.txt

# Download models from web into "models" folder so they are not downloaded for each container run.
# A failed or broken download stops the build: an image with a broken model fails only later on some documents.
RUN set -e ; \
    models_path=/usr/paddlex/models/ ; \
    mkdir -p ${models_path} ; \
    for model in PP-DocLayout-L RT-DETR-H_layout_17cls PP-LCNet_x1_0_table_cls RT-DETR-L_wired_table_cell_det RT-DETR-L_wireless_table_cell_det PP-FormulaNet-L; do \
        if [ ! -d ${models_path}${model} ]; then \
            curl -fsSL --retry 5 --retry-all-errors -o ${models_path}${model}.tar https://paddle-model-ecology.bj.bcebos.com/paddlex/official_inference_model/paddle3.0.0/${model}_infer.tar ; \
            tar -xf ${models_path}${model}.tar ; \
            mv ${model}_infer ${models_path}${model} ; \
            rm ${models_path}${model}.tar ; \
        fi ; \
        for file in inference.json inference.pdiparams inference.yml; do \
            if [ ! -s ${models_path}${model}/${file} ]; then echo "Model ${model} is missing ${file}" ; exit 1 ; fi ; \
        done ; \
    done

# Download fonts from web into "fonts" folder so they are not downloaded for each container run
RUN set -e ; \
    font_path=/usr/paddlex/venv/lib/python3.12/site-packages/paddlex/utils/fonts/ ; \
    for font in PingFang-SC-Regular.ttf simfang.ttf; do \
        if [ ! -f ${font_path}${font} ]; then \
            curl -fsSL --retry 5 --retry-all-errors -o ${font_path}${font} https://paddle-model-ecology.bj.bcebos.com/paddlex/PaddleX3.0/fonts/${font} ; \
        fi ; \
        if [ ! -s ${font_path}${font} ]; then echo "Font ${font} is missing" ; exit 1 ; fi ; \
    done

# Create required folders
RUN mkdir -p /data

# Copy config and sources
COPY config.json /usr/paddlex/
COPY src/ /usr/paddlex/src/

# License
COPY THIRD_PARTY_LICENSES.md /THIRD_PARTY_LICENSES.md
LABEL license="https://pdfix.net/terms (PDFix SDK), Apache-2.0 (PaddleX / PaddlePaddle and models, OpenCV), MIT (latex2mathml)"

ENTRYPOINT ["/usr/paddlex/venv/bin/python3", "/usr/paddlex/src/main.py"]
