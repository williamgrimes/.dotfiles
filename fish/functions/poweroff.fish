function poweroff -d "Poweroff with delay." 
    set countdown 5 
    echo "Starting poweroff countdown (Ctrl+C to cancel) ..." 
    for i in (seq $countdown -1 1) 
        echo -n "... $i" 
        sleep 1 
    end 
    echo -e "\nPoweroff now!" 
    /sbin/poweroff 
end 


