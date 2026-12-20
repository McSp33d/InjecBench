set -e
echo "Building..."
pip install -r requirements.txt
python -m build
