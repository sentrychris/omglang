git init -q q; cd q; seq 1 30 > f; seq 1 5 > g; git add .; git commit -qm a; sed -i 's/^2$/two/; s/^25$/25x/' f; echo 6 >> g; git commit -qam b; sed -i 's/^3$/three/; s/^28$/28x/' f; git add f; sed -i 's/^10$/ten/' f; echo w >> g
printf 'y\nn\n' | git reset -p; echo "[$?]"; git diff --cached; git diff; git add .
printf 'y\ny\nn\nn\n' | git reset -p HEAD~1; echo "[$?]"; git diff --cached; git reset -q; git add f
printf 'y\nn\nn\nn\n' | git checkout -p; echo "[$?]"; git diff; git diff --cached --stat; sed -i 's/^20$/twenty/' f
printf 'y\nn\ny\ny\ny\ny\n' | git checkout -p HEAD; echo "[$?]"; git diff HEAD; git status -s; sed -i 's/^20$/twenty/' f
printf 'y\nn\ny\ny\ny\ny\n' | git checkout -p HEAD~1 -- f; echo "[$?]"; git diff HEAD; git status -s; sed -i 's/^20$/TW/; s/^8$/eight/' f
printf 'y\nn\nn\nn\nn\n' | git restore -p f; git diff; printf 'n\ny\nn\nn\nn\n' | git restore -p -s HEAD f; git diff; printf 'n\ny\nn\nn\nn\n' | git restore -p -s HEAD~1; git diff; printf 'y\nn\nn\nn\nn\n' | git restore -p -S f; git diff --cached; printf 'y\nn\nn\nn\nn\n' | git restore -p -S -W f; git status -s
