kubectl run reach -n instavote --rm -i -q --restart=Never --image=busybox:1.37.0 -- nc -zv -w 3 db-alias 5432
