using UnityEngine;
#if ENABLE_INPUT_SYSTEM
using UnityEngine.InputSystem;
#endif
[DefaultExecutionOrder(-100)]
[DisallowMultipleComponent]
[RequireComponent(typeof(Camera))]
public class Inca_PlaytestCamera : MonoBehaviour
{
    public float moveSpeed=25f, minSpeed=2f, maxSpeed=300f;
    public float sprintMultiplier=4f, precisionMultiplier=.2f, mouseSensitivity=.15f;
    public float groundClearance=1.7f;
    public bool keepAboveTerrain=true;
    public static bool IsLooking {get;private set;}
    float yaw,pitch;
    void OnEnable(){yaw=transform.eulerAngles.y;pitch=Mathf.DeltaAngle(0,transform.eulerAngles.x);}
    void Update(){
        Vector2 delta=Vector2.zero;float x=0,z=0,y=0,scroll=0;bool look=false,fast=false,slow=false;
#if ENABLE_INPUT_SYSTEM
        var k=Keyboard.current;var m=Mouse.current;if(k==null||m==null)return;
        look=m.rightButton.isPressed;delta=m.delta.ReadValue();scroll=m.scroll.ReadValue().y/120f;
        x=(k.dKey.isPressed?1:0)-(k.aKey.isPressed?1:0);z=(k.wKey.isPressed?1:0)-(k.sKey.isPressed?1:0);y=(k.eKey.isPressed?1:0)-(k.qKey.isPressed?1:0);
        fast=k.leftShiftKey.isPressed||k.rightShiftKey.isPressed;slow=k.leftCtrlKey.isPressed||k.rightCtrlKey.isPressed;
#elif ENABLE_LEGACY_INPUT_MANAGER
        look=Input.GetMouseButton(1);delta=new Vector2(Input.GetAxisRaw("Mouse X"),Input.GetAxisRaw("Mouse Y"))*10f;scroll=Input.mouseScrollDelta.y;
        x=(Input.GetKey(KeyCode.D)?1:0)-(Input.GetKey(KeyCode.A)?1:0);z=(Input.GetKey(KeyCode.W)?1:0)-(Input.GetKey(KeyCode.S)?1:0);y=(Input.GetKey(KeyCode.E)?1:0)-(Input.GetKey(KeyCode.Q)?1:0);
        fast=Input.GetKey(KeyCode.LeftShift)||Input.GetKey(KeyCode.RightShift);slow=Input.GetKey(KeyCode.LeftControl)||Input.GetKey(KeyCode.RightControl);
#endif
        IsLooking=look;
        if(look){yaw+=delta.x*mouseSensitivity;pitch=Mathf.Clamp(pitch-delta.y*mouseSensitivity,-89,89);transform.rotation=Quaternion.Euler(pitch,yaw,0);moveSpeed=Mathf.Clamp(moveSpeed*Mathf.Pow(1.2f,Mathf.Clamp(scroll,-5,5)),minSpeed,maxSpeed);}
        if(!look && Inca_DistrictPlaytest.EditingName)return;
        Vector3 direction=transform.right*x+transform.forward*z+Vector3.up*y;
        Vector3 p=transform.position+Vector3.ClampMagnitude(direction,1)*moveSpeed*(fast?sprintMultiplier:slow?precisionMultiplier:1)*Time.unscaledDeltaTime;
        if(keepAboveTerrain)foreach(var t in Terrain.activeTerrains){var o=t.transform.position;var s=t.terrainData.size;if(p.x>=o.x&&p.x<=o.x+s.x&&p.z>=o.z&&p.z<=o.z+s.z){p.y=Mathf.Max(p.y,t.SampleHeight(p)+o.y+groundClearance);break;}}
        transform.position=p;
    }
    void OnDisable(){IsLooking=false;}
}
