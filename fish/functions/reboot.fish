function reboot -d "Reboot with delay." 
    set countdown 5 
    echo "Starting reboot countdown (Ctrl+C to cancel) ..." 
    for i in (seq $countdown -1 1) 
        echo -n "... $i" 
        sleep 1 
    end 
    echo -e "\nRebooting now!" 
    /sbin/reboot 
end 


