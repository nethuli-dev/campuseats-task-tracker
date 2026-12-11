# Lab 05 evidence: checkpoints 1–5 (Dhanapala N.N · IT24101574)

Generated from the saved outputs of `lab.ipynb` after it was executed top to bottom against the live
Gemini API (free tier). Text is copied verbatim from the kernel outputs; only the long base64
`signature` blobs Gemini attaches to replies are shortened, and library UserWarnings are omitted.

## Checkpoint 1: amnesia, the fix, and the persona (Task 01, Exercise 1.1)

**Cell 9:** `# 2. The amnesia demo — a SECOND, FRESH call knows nothing about the first`

```text
I don't know your name because you haven't told me yet! What would you like me to call you?
```

**Cell 10:** `# 3. The fix: memory is YOUR code re-sending the history`

```text
Your name is Nadia.
```

**Cell 12:** `# YOUR TURN — Exercise 1.1`

```text
WITH persona   : Arrr, yer name be Nadia, the finest scallywag to ever grace me deck!
WITHOUT persona: Yer name be Nadia, captain!
```

## Task 02 TODO 1: one raw tool call

**Cell 17:** `# YOUR TURN — TODO 1: bind the tools, then inspect ONE raw tool call.`

```text
content   : []
tool_calls: [{'name': 'get_weather', 'args': {'city': 'Colombo'}, 'id': 'call_17611088741755156643', 'type': 'tool_call'}]
```

## Checkpoint 2: the hand-rolled loop + instrumentation (Task 02, Exercise 2.4)

**Cell 20:** `# Run it on a task that needs TWO tools, the second conditioned on the first`

```text
Q: If it's above 30 C in Colombo I need 3 fans at Rs. 4500 each, otherwise 1. What do I spend?
  [step 0] get_weather({'city': 'Colombo'})
  [step 1] calculator({'expression': '3 * 4500'})
Answer: Since it is 31°C in Colombo (above 30°C), you need 3 fans. 

Your total spend is **Rs. 13500**.
```

**Cell 22:** `# YOUR TURN — Exercise 2.4: instrument the loop.`

```text
[step 0] get_weather({'city': 'Colombo'})
  [step 1] calculator({'expression': '3 * 4500'})
{'answer': 'Since it is 31°C in Colombo (above 30°C), you need 3 fans. \n\nYour total spend is **Rs. 13500**.', 'stop_reason': 'answered', 'messages': 7, 'total_tokens': 722, 'tokens_per_call': [196, 236, 290]}
```

## Checkpoint 3: create_agent streamed + transcript dump (Task 03, Exercise 3.1)

**Cell 27:** `# Stream it to watch the same loop you wrote, live`

```text
================================ Human Message =================================

If it's above 30 C in Colombo I need 3 fans at Rs. 4500 each, otherwise 1. What do I spend?
================================== Ai Message ==================================

[]
Tool Calls:
  get_weather (call_13551154224308709481)
 Call ID: call_13551154224308709481
  Args:
    city: Colombo
================================= Tool Message =================================
Name: get_weather

31 C, humid, thunderstorms
================================== Ai Message ==================================

[]
Tool Calls:
  calculator (call_2940281064874735556)
 Call ID: call_2940281064874735556
  Args:
    expression: 3 * 4500
================================= Tool Message =================================
Name: calculator

13500
================================== Ai Message ==================================

[{'type': 'text', 'text': 'The temperature in Colombo is 31 C (above 30 C), so you need 3 fans. \n\nYour total spend is **Rs. 13,500**.', 'extras': {'signature': '…(truncated)'}}]
```

**Cell 28:** `# YOUR TURN — Exercise 3.1: find YOUR loop inside the framework's transcript.`

```text
HumanMessage  If it's above 30 C in Colombo I need 3 fans at Rs. 4500 each, otherwis
AIMessage     []
ToolMessage   31 C, humid, thunderstorms
AIMessage     []
ToolMessage   13500
AIMessage     [{'type': 'text', 'text': 'The temperature in Colombo is 31 C (above 3
```

## Checkpoint 4: my own agent chaining two tools + break-it experiments (Task 04)

**Cell 31:** `# YOUR TURN — 4.1: your tools. Three tools of my own, each with type hints and`

```text
================================ Human Message =================================

My exam is on 2027-03-15. How many WEEKS until then?
================================== Ai Message ==================================

[]
Tool Calls:
  days_until (call_10409525964054980127)
 Call ID: call_10409525964054980127
  Args:
    date_iso: 2027-03-15
================================= Tool Message =================================
Name: days_until

95 days
================================== Ai Message ==================================

[]
Tool Calls:
  unit_convert (call_11723390578983717485)
 Call ID: call_11723390578983717485
  Args:
    to_unit: weeks
    from_unit: days
    value: 95
================================= Tool Message =================================
Name: unit_convert

13.57 weeks
================================== Ai Message ==================================

[{'type': 'text', 'text': 'There are about 13.57 weeks (or 95 days) until your exam on March'}, {'type': 'text', 'text': ' 15, 2027! Good luck with your prep! 📚✨', 'extras': {'signature': '…(truncated)'}}]
```

**Cell 32:** `# YOUR TURN — 4.2a BREAK IT: sabotage the documentation.`

```text
run 1: There are 380 days until December 25, 2027! Let me know if you need help with anything else for your SLIIT studies.
run 2: There are 380 days until December 25, 2027!
run 3: There are 380 days until December 25, 2027! Let me know if you need help with anything else for your SLIIT studies.
```

**Cell 33:** `# YOUR TURN — 4.2b BREAK IT: poison a result.`

```text
================================ Human Message =================================

What's the population of Colombo?
================================== Ai Message ==================================

[]
Tool Calls:
  flaky_lookup (call_7105414917322672634)
 Call ID: call_7105414917322672634
  Args:
    city: Colombo
---------------------------------------------------------------------------
RuntimeError                              Traceback (most recent call last)
Cell In[20], line 16
     12 broken_agent = create_agent(
     13     llm, tools=[flaky_lookup],
     14     system_prompt="You are a precise assistant. Use tools for facts.",
     15 )
---> 16 for chunk in broken_agent.stream(
     17     {"messages": [{"role": "user", "content": "What's the population of Colombo?"}]},
     18     stream_mode="values",
     19 ):

File <venv>/lib/python3.12/site-packages/langgraph/pregel/main.py:3080, in Pregel.stream(self, input, config, context, stream_mode, print_mode, output_keys, interrupt_before, interrupt_after, durability, control, subgraphs, debug, version, **kwargs)
   3078 for task in loop.match_cached_writes():
   3079     loop.put_writes(task.id, task.writes, cached=True)
-> 3080 for _ in runner.tick(
   3081     [t for t in loop.tasks.values() if not t.writes],
   3082     timeout=self.step_timeout,
   3083     get_waiter=get_waiter,
   3084     schedule_task=loop.accept_push,
   3085 ):
   3086     # emit output
   3087     yield from _output(
   3088         stream_mode,
   3089         print_mode,
   (...)   3095         _state_mapper,
   3096     )
   3097 loop.after_tick()

File <venv>/lib/python3.12/site-packages/langgraph/pregel/_runner.py:210, in PregelRunner.tick(self, tasks, reraise, timeout, retry_policy, get_waiter, schedule_task)
    208 scheduled_error_handler = False
    209 try:
--> 210     run_with_retry(
    211         t,
    212         retry_policy,
    213         configurable={
    214             CONFIG_KEY_CALL: partial(
    215                 _call,
    216                 weakref.ref(t),
    217                 retry_policy=retry_policy,
    218                 futures=weakref.ref(futures),
    219                 schedule_task=schedule_task,
    220                 submit=self.submit,
    221             ),
    222         },
    223     )
    224     self.commit(t, None)
    225 except Exception as exc:

File <venv>/lib/python3.12/site-packages/langgraph/pregel/_retry.py:626, in run_with_retry(task, retry_policy, configurable)
    624     task.writes.clear()
    625     # run the task
--> 626     return task.proc.invoke(task.input, config)
    627 except ParentCommand as exc:
    628     ns: str = config[CONF][CONFIG_KEY_CHECKPOINT_NS]

File <venv>/lib/python3.12/site-packages/langgraph/_internal/_runnable.py:788, in RunnableSeq.invoke(self, input, config, **kwargs)
    786     # run in context
    787     with set_config_context(config, run) as context:
--> 788         input = context.run(step.invoke, input, config, **kwargs)
    789 else:
    790     input = step.invoke(input, config)

File <venv>/lib/python3.12/site-packages/langgraph/_internal/_runnable.py:476, in RunnableCallable.invoke(self, input, config, **kwargs)
    474         run_manager.on_chain_end(ret)
    475 else:
--> 476     ret = self.func(*args, **kwargs)
    477 if self.recurse and isinstance(ret, Runnable):
    478     return ret.invoke(input, config)

File <venv>/lib/python3.12/site-packages/langgraph/prebuilt/tool_node.py:844, in ToolNode._func(self, input, config, runtime)
    842 input_types = [input_type] * len(tool_calls)
    843 with get_executor_for_config(config) as executor:
--> 844     outputs = list(
    845         executor.map(self._run_one, tool_calls, input_types, tool_runtimes)
    846     )
    848 return self._combine_tool_outputs(outputs, input_type)

File /opt/homebrew/Cellar/python@3.12/3.12.16/Frameworks/Python.framework/Versions/3.12/lib/python3.12/concurrent/futures/_base.py:619, in Executor.map.<locals>.result_iterator()
    616 while fs:
    617     # Careful not to keep a reference to the popped future
    618     if timeout is None:
--> 619         yield _result_or_cancel(fs.pop())
    620     else:
    621         yield _result_or_cancel(fs.pop(), end_time - time.monotonic())

File /opt/homebrew/Cellar/python@3.12/3.12.16/Frameworks/Python.framework/Versions/3.12/lib/python3.12/concurrent/futures/_base.py:317, in _result_or_cancel(***failed resolving arguments***)
    315 try:
    316     try:
--> 317         return fut.result(timeout)
    318     finally:
    319         fut.cancel()

File /opt/homebrew/Cellar/python@3.12/3.12.16/Frameworks/Python.framework/Versions/3.12/lib/python3.12/concurrent/futures/_base.py:449, in Future.result(self, timeout)
    447     raise CancelledError()
    448 elif self._state == FINISHED:
--> 449     return self.__get_result()
    451 self._condition.wait(timeout)
    453 if self._state in [CANCELLED, CANCELLED_AND_NOTIFIED]:

File /opt/homebrew/Cellar/python@3.12/3.12.16/Frameworks/Python.framework/Versions/3.12/lib/python3.12/concurrent/futures/_base.py:401, in Future.__get_result(self)
    399 if self._exception:
    400     try:
--> 401         raise self._exception
    402     finally:
    403         # Break a reference cycle with the exception in self._exception
    404         self = None

File /opt/homebrew/Cellar/python@3.12/3.12.16/Frameworks/Python.framework/Versions/3.12/lib/python3.12/concurrent/futures/thread.py:59, in _WorkItem.run(self)
     56     return
     58 try:
---> 59     result = self.fn(*self.args, **self.kwargs)
     60 except BaseException as exc:
     61     self.future.set_exception(exc)

File <venv>/lib/python3.12/site-packages/langchain_core/runnables/config.py:650, in ContextThreadPoolExecutor.map.<locals>._wrapped_fn(*args)
    649 def _wrapped_fn(*args: Any) -> T:
--> 650     return contexts.pop().run(fn, *args)

File <venv>/lib/python3.12/site-packages/langgraph/prebuilt/tool_node.py:1077, in ToolNode._run_one(self, call, input_type, tool_runtime)
   1073 config = tool_runtime.config
   1075 if self._wrap_tool_call is None:
   1076     # No wrapper - execute directly
-> 1077     return self._execute_tool_sync(tool_request, input_type, config)
   1079 # Define execute callable that can be called multiple times
   1080 def execute(req: ToolCallRequest) -> ToolMessage | Command:

File <venv>/lib/python3.12/site-packages/langgraph/prebuilt/tool_node.py:1037, in ToolNode._execute_tool_sync(self, request, input_type, config)
   1034     raise
   1036 # Error is handled - create error ToolMessage
-> 1037 content = _handle_tool_error(e, flag=self._handle_tool_errors)
   1038 return ToolMessage(
   1039     content=content,
   1040     name=call["name"],
   1041     tool_call_id=call["id"],
   1042     status="error",
   1043 )

File <venv>/lib/python3.12/site-packages/langgraph/prebuilt/tool_node.py:456, in _handle_tool_error(e, flag)
    454     content = flag
    455 elif callable(flag):
--> 456     content = flag(e)  # type: ignore [assignment, call-arg]
    457 else:
    458     msg = (
    459         f"Got unexpected type of `handle_tool_error`. Expected bool, str "
    460         f"or callable. Received: {flag}"
    461     )

File <venv>/lib/python3.12/site-packages/langgraph/prebuilt/tool_node.py:413, in _default_handle_tool_errors(e)
    411 if isinstance(e, ToolInvocationError):
    412     return e.message
--> 413 raise e

File <venv>/lib/python3.12/site-packages/langgraph/prebuilt/tool_node.py:980, in ToolNode._execute_tool_sync(self, request, input_type, config)
    978 try:
    979     try:
--> 980         response = tool.invoke(call_args, config)
    981     except ValidationError as exc:
    982         if is_invalid_resume(exc):
    983             # An `interrupt()` in this tool, or in a graph it ran, got a resume
    984             # value that doesn't match its `response_schema`. That's not a bad
    985             # tool argument: fail the run so the interrupt can be answered again.

File <venv>/lib/python3.12/site-packages/langchain_core/tools/base.py:765, in BaseTool.invoke(self, input, config, **kwargs)
    757 @override
    758 def invoke(
    759     self,
   (...)    762     **kwargs: Any,
    763 ) -> Any:
    764     tool_input, kwargs = _prep_run_args(input, config, **kwargs)
--> 765     return self.run(tool_input, **kwargs)

File <venv>/lib/python3.12/site-packages/langchain_core/tools/base.py:1133, in BaseTool.run(self, tool_input, verbose, start_color, color, callbacks, tags, metadata, run_name, run_id, config, tool_call_id, **kwargs)
   1131 if error_to_raise:
   1132     run_manager.on_tool_error(error_to_raise, tool_call_id=tool_call_id)
-> 1133     raise error_to_raise
   1134 output = _format_output(content, artifact, tool_call_id, self.name, status)
   1135 run_manager.on_tool_end(output, color=color, name=self.name, **kwargs)

File <venv>/lib/python3.12/site-packages/langchain_core/tools/base.py:1099, in BaseTool.run(self, tool_input, verbose, start_color, color, callbacks, tags, metadata, run_name, run_id, config, tool_call_id, **kwargs)
   1097     if config_param := _get_runnable_config_param(self._run):
   1098         tool_kwargs |= {config_param: config}
-> 1099     response = context.run(self._run, *tool_args, **tool_kwargs)
   1100 if self.response_format == "content_and_artifact":
   1101     msg = (
   1102         "Since response_format='content_and_artifact' "
   1103         "a two-tuple of the message content and raw tool output is "
   1104         f"expected. Instead, generated response is of type: "
   1105         f"{type(response)}."
   1106     )

File <venv>/lib/python3.12/site-packages/langchain_core/tools/structured.py:152, in StructuredTool._run(self, config, run_manager, *args, **kwargs)
    150     if config_param := _get_runnable_config_param(self.func):
    151         kwargs[config_param] = config
--> 152     return self.func(*args, **kwargs)
    153 msg = "StructuredTool does not support sync invocation."
    154 raise NotImplementedError(msg)

Cell In[20], line 9, in flaky_lookup(city)
      6 @tool
      7 def flaky_lookup(city: str) -> str:
      8     """Look up the population of a city."""
----> 9     raise RuntimeError("service unavailable")

RuntimeError: service unavailable
During task with name 'tools' and id '8a4276f4-5a29-c2cd-4a8b-c97dedebedc3'
```

## Checkpoint 5: the API: /tools, a two-step /agent/run trace, my added tool (Task 05, Exercise 5.1)

**Cell 36:** `# Start the API in a background thread (works on macOS / Windows / Linux)`

```text
API up  -> http://127.0.0.1:53296
Swagger -> http://127.0.0.1:53296/docs
{'status': 'ok', 'provider': 'Google AI Studio (Gemini API, free tier)', 'model': 'gemini-3.5-flash-lite', 'api_key_configured': True}
```

**Cell 37:** `# What the service advertises to the model`

```text
get_weather  Current weather for a city. Use whenever the user asks about weather.
             args: ['city']
calculator   Evaluate an arithmetic expression, e.g. '23*4+1'. Digits and + - * / (
             args: ['expression']
split_bill   Split a bill of `total` among `people`, adding `tip_percent`% tip.
             args: ['total', 'people', 'tip_percent']
unit_convert Convert a number between units. Supported pairs: days<->weeks,
    hou
             args: ['value', 'from_unit', 'to_unit']
```

**Cell 38:** `# Run the workflow over HTTP — note that the TRACE comes back with the answer`

```text
answer     : Since the temperature in Colombo is 31°C (which is above 30°C), you need 3 fans. 

3 fans at Rs. 4500 each will cost you **Rs. 13,500**.
stop reason: answered | messages: 7 | tokens: 1335 | seconds: 24.18
  step 0: get_weather({'city': 'Colombo'}) -> 31°C, humid, thunderstorms
  step 1: calculator({'expression': '3 * 4500'}) -> 13500
```

**Cell 40:** `# YOUR TURN — Exercise 5.1: make the service yours.`

```text
tools advertised: ['get_weather', 'calculator', 'split_bill', 'unit_convert']
14.91 miles in total.
stop reason: answered | tokens: 1270
  calculator {'expression': '12 + 12'} -> 24
  unit_convert {'to_unit': 'miles', 'from_unit': 'km', 'value': 24} -> 14.91 miles
```
